"""Genera sonidos con ElevenLabs (sound-generation) y los registra en generated.json.
Uso: python3 generate_sounds.py <carpeta> Nombre=duración|texto ...   (clave en .env)
Con `Nombre=duración+loop|texto` pide un sonido que se repite sin corte (ambiente).
Cada sonido queda con su pico a -1 dB (ffmpeg)."""
import json, re, subprocess, sys, pathlib

ROOT = pathlib.Path(__file__).parent
PREFIX = "Stylized fantasy action game sound effect, punchy and clean, dry close mic, no music, no voice. "

def key():
    for line in (ROOT.parent.parent / ".env").read_text().splitlines():
        if line.startswith("ELEVENLABS_API_KEY="):
            return line.split("=", 1)[1].strip()

def normalize(path):
    """Lleva el pico del sonido a -1 dB (algunos salen a -9 dB o casi mudos)."""
    probe = subprocess.run(["ffmpeg", "-i", str(path), "-af", "volumedetect", "-f", "null", "-"],
                           capture_output=True, text=True).stderr
    peak = float(re.search(r"max_volume: (-?[\d.]+) dB", probe).group(1))
    tmp = path.with_suffix(".tmp.mp3")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-af", f"volume={-1 - peak}dB",
                    "-b:a", "128k", str(tmp)], check=True)
    tmp.replace(path)
    return peak

def main():
    folder = sys.argv[1]
    reg_path = ROOT / "generated.json"
    reg = json.loads(reg_path.read_text())
    (ROOT / folder).mkdir(exist_ok=True)
    for arg in sys.argv[2:]:
        head, text = arg.split("|", 1)
        name, dur = head.split("=")
        loop = dur.endswith("+loop")
        dur = dur.removesuffix("+loop")
        request = {"text": PREFIX + text, "duration_seconds": float(dur), "prompt_influence": 0.6}
        if loop:
            request["loop"] = True
            request["model_id"] = "eleven_text_to_sound_v2"
        body = json.dumps(request).encode()
        out = ROOT / folder / f"{name}.mp3"
        subprocess.run(["curl", "-sf", "-X", "POST", "-H", f"xi-api-key: {key()}", "-H", "Content-Type: application/json",
                        "-d", body.decode(), "-o", str(out),
                        "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128"], check=True)
        peak = normalize(out)
        reg[name] = {"variant": f"{folder}/{name}", "folder": folder, "text": PREFIX + text, "duration": float(dur)}
        if loop:
            reg[name]["loop"] = True
        print(name, out.stat().st_size, f"pico original {peak} dB")
    reg_path.write_text(json.dumps(reg, indent=2, ensure_ascii=False))

main()
