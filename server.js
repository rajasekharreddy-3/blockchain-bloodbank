const express = require("express");
const path = require("path");
const mongoose = require("mongoose");

const app = express();
const port = 3000;

// parse JSON bodies sent by the client
app.use(express.json());

// serve static files (HTML, CSS, JS)
app.use(express.static(path.join(__dirname, "public")));

// --- MongoDB setup -------------------------------------------------------
// connection string provided by user
const mongoConnString =
  "mongodb+srv://mallidirajasekharreddy158:Rajesh123.@cluster0.v6mss.mongodb.net/?appName=Cluster0";

// connect using mongoose
mongoose
  .connect(mongoConnString, {
    useNewUrlParser: true,
    useUnifiedTopology: true,
  })
  .then(() => console.log("Connected to MongoDB"))
  .catch((err) => console.error("MongoDB connection error", err));

// basic user schema: only email, password and wallet (and optional type)
const userSchema = new mongoose.Schema({
  email: { type: String, required: true, unique: true },
  password: { type: String, required: true },
  wallet: { type: String, required: true },
  userType: { type: String, enum: ["Donor", "Patient"] },
});
const User = mongoose.model("User", userSchema);
// ------------------------------------------------------------------------

// register endpoint (stores user in MongoDB)
app.post("/api/register", async (req, res) => {
  const { email, password, wallet, userType } = req.body;
  try {
    const user = new User({ email, password, wallet, userType });
    await user.save();
    return res.json({ success: true });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false, error: err.message });
  }
});

// login endpoint: find matching document
app.post("/api/login", async (req, res) => {
  const { email, password, wallet } = req.body;
  try {
    const user = await User.findOne({ email, password, wallet });
    if (user) {
      return res.json({ success: true, userType: user.userType });
    }
    return res.status(401).json({ success: false });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false });
  }
});

// reset password endpoint used by "forgot password"
app.post("/api/reset", async (req, res) => {
  const { email, wallet, newPassword } = req.body;
  try {
    const user = await User.findOne({ email, wallet });
    if (!user) {
      return res.status(404).json({ success: false });
    }
    user.password = newPassword;
    await user.save();
    return res.json({ success: true });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ success: false });
  }
});

// start the server
app.listen(port, () => {
  console.log(`Server is running at http://localhost:${port}`);
});
