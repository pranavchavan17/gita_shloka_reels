import fs from "fs";
import os from "os";
import path from "path";
import { execFileSync } from "child_process";
import { MsEdgeTTS, OUTPUT_FORMAT } from "msedge-tts";

const INPUT_JSON = "assets/data/shlokas.json";
const OUTPUT_DIR = "assets/audio";

const VOICES = {
  en: "en-IN-NeerjaNeural",
  mr: "mr-IN-AarohiNeural",
  hi: "hi-IN-SwaraNeural",
};

const escapeXml = (str) =>
  str.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

async function generateOne(text, voice, outPath) {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "gita-tts-"));
  try {
    const tts = new MsEdgeTTS({ connectionTimeoutMs: 15000, synthesisTimeoutMs: 60000 });
    await tts.setMetadata(voice, OUTPUT_FORMAT.WEBM_24KHZ_16BIT_MONO_OPUS);
    const { audioFilePath } = await tts.toFile(tmpDir, escapeXml(text), { rate: "-4%" });
    execFileSync(
      "ffmpeg",
      ["-y", "-i", audioFilePath, "-ac", "1", "-ar", "24000", "-c:a", "libopus", "-b:a", "24k", outPath],
      { stdio: "ignore" }
    );
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
}

async function main() {
  fs.mkdirSync(OUTPUT_DIR, { recursive: true });
  const data = JSON.parse(fs.readFileSync(INPUT_JSON, "utf8"));
  const shlokas = data.shlokas;

  for (const item of shlokas) {
    for (const lang of ["en", "mr", "hi"]) {
      const filename = item.audio[lang];
      const outPath = path.join(OUTPUT_DIR, filename);
      if (fs.existsSync(outPath) && fs.statSync(outPath).size > 1000) continue;

      const spokenText = `${item[lang].meaning}. ${item[lang].life_lesson}`;
      let ok = false;
      for (let attempt = 1; attempt <= 3 && !ok; attempt++) {
        try {
          console.log(`[${item.order_index}/${shlokas.length}] Generating ${filename} (${VOICES[lang]})...`);
          await generateOne(spokenText, VOICES[lang], outPath);
          ok = true;
        } catch (err) {
          console.warn(`Retry ${attempt} failed for ${filename}: ${err.message}`);
          await new Promise((r) => setTimeout(r, 1500 * attempt));
        }
      }
      if (!ok) throw new Error(`Failed to generate ${filename}`);
    }
  }
  console.log("All 141 natural neural voiceovers generated!");
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
