// cloudinary_delete_server.js
const express = require('express');
const cloudinary = require('cloudinary').v2;
const cors = require('cors');

const app = express();
app.use(express.json());
app.use(cors()); // Allow requests from your Flutter app

cloudinary.config({
  cloud_name: 'dikbnjnt0',
  api_key: 'rBXG6e7CUOByX1TQ6PrYUWlAF-Y',
  api_secret: 'YOUR_API_SECRET' // <--- Replace with your real secret, keep this private!
});

app.post('/delete-image', async (req, res) => {
  const { public_id } = req.body;
  if (!public_id) return res.status(400).json({ error: 'public_id required' });
  try {
    await cloudinary.uploader.destroy(public_id);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`Server running on port ${PORT}`)); 