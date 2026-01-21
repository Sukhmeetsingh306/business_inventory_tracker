import mongoose from "mongoose";

const CounterSchema = new mongoose.Schema({
  name: { type: String, required: true },
  userId: { type: mongoose.Schema.Types.ObjectId, required: true },
  seq: { type: Number, default: 0 },
});

CounterSchema.index({ name: 1, userId: 1 }, { unique: true });

export default mongoose.model("Counter", CounterSchema);
