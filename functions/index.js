const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

const db = admin.database();

exports.logAttendance = functions.https.onRequest(async (req, res) => {
  try {
    if (req.method !== "POST") {
      return res.status(405).send({ error: "Method not allowed" });
    }

    const { uid, timestamp, device } = req.body;
    if (!uid || !timestamp || !device) {
      return res.status(400).send({ error: "Missing required fields" });
    }

    const timestampObj = new Date(timestamp);
    const nowIST = new Date(timestampObj.getTime() + (5.5 * 60 * 60 * 1000));
    const dateKey = nowIST.toISOString().split("T")[0];

    const nfcMapSnap = await db.ref(`nfc_map/${uid}`).once("value");
    if (!nfcMapSnap.exists()) {
      return res.status(404).send({ error: "UID not mapped to any student" });
    }
    const regNo = nfcMapSnap.val();

    const userSnap = await db.ref("users").orderByChild("reg_no").equalTo(regNo).once("value");
    if (!userSnap.exists()) {
      return res.status(404).send({ error: "Student not found" });
    }
    const userData = Object.values(userSnap.val())[0];
    const { semester, section, name } = userData;

    const timetableSnap = await db.ref(`timetables/${semester}/${section}/days`).once("value");
    if (!timetableSnap.exists()) {
      return res.status(404).send({ error: "No timetable found for section" });
    }
    const timetable = timetableSnap.val();

    const dayNames = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"];
    const todayKey = dayNames[nowIST.getDay()];
    const todaySchedule = timetable[todayKey];
    if (!todaySchedule) {
      return res.status(400).send({ error: "No classes today" });
    }

    const configSnap = await db.ref("config/attendance_window").once("value");
    const { open_before_minutes, close_after_minutes } = configSnap.val();

    let marked = false;
    for (const period of todaySchedule) {
      const [hour, minute] = period.start.split(":").map(Number);
      const startTime = new Date(nowIST);
      startTime.setHours(hour, minute, 0, 0);

      const openTime = new Date(startTime.getTime() - open_before_minutes * 60 * 1000);
      const closeTime = new Date(startTime.getTime() + close_after_minutes * 60 * 1000);

      if (nowIST >= openTime && nowIST <= closeTime) {
        await db.ref(`attendance/${dateKey}/${regNo}/${period.period}`).set({
          period_code: period.code,
          status: "present",
          timestamp: nowIST.toISOString().replace("T", " ").split(".")[0],
          uid,
          device,
          name
        });
        marked = true;
        break;
      }
    }

    if (!marked) {
      return res.status(400).send({ error: "Not within any valid attendance window" });
    }

    return res.status(200).send({ success: true, message: "Attendance marked successfully" });
  } catch (err) {
    console.error("Error marking attendance:", err);
    return res.status(500).send({ error: "Internal server error" });
  }
});
