import asyncio
import json
import os
import edge_tts
from pydub import AudioSegment

INPUT_JSON = (
    "assets/data/shlokas.json"
    if os.path.exists("assets/data/shlokas.json")
    else "shlokas.json"
)
OUTPUT_DIR = "assets/audio"

# Natural Indian Neural Voices (Free via edge-tts)
VOICES = {
    "en": "en-IN-NeerjaNeural",   # Clear Indian English female voice
    "mr": "mr-IN-AarohiNeural",   # Natural Marathi female voice
    "hi": "hi-IN-SwaraNeural",    # Natural Hindi female voice
}


async def synthesize_to_ogg(text: str, voice: str, out_ogg_path: str):
    temp_mp3 = out_ogg_path + ".tmp.mp3"
    communicate = edge_tts.Communicate(text=text, voice=voice, rate="-4%")
    await communicate.save(temp_mp3)

    # Convert to 32 kbps mono OGG (~180-230 KB per 1-min reel)
    audio = AudioSegment.from_mp3(temp_mp3)
    audio = audio.set_channels(1).set_frame_rate(24000)
    audio.export(out_ogg_path, format="ogg", codec="libopus", bitrate="32k")
    os.remove(temp_mp3)


async def main():
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    with open(INPUT_JSON, "r", encoding="utf-8") as f:
        data = json.load(f)

    shlokas = data["shlokas"]
    print(f"Found {len(shlokas)} shlokas in {INPUT_JSON}. Generating 3 language voiceovers each...")

    for item in shlokas:
        idx = item["order_index"]
        for lang in ["en", "mr", "hi"]:
            filename = item["audio"][lang]
            out_path = os.path.join(OUTPUT_DIR, filename)

            if os.path.exists(out_path):
                print(f"[SKIP] {filename} already exists")
                continue

            spoken_text = f"{item[lang]['meaning']} ... {item[lang]['life_lesson']}"
            print(f"[{idx}/{len(shlokas)}] Generating {filename} ({VOICES[lang]})...")
            await synthesize_to_ogg(spoken_text, VOICES[lang], out_path)

    print("Done! All .ogg files are ready inside assets/audio/.")


if __name__ == "__main__":
    asyncio.run(main())
