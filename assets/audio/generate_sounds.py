"""Genera sonidos con ElevenLabs (sound-generation) y los registra en generated.json.
Uso: python3 generate_sounds.py <carpeta> Nombre=duración|texto ...   (clave en .env)"""
import json, subprocess, sys, pathlib

ROOT = pathlib.Path(__file__).parent
PREFIX = "Stylized fantasy action game sound effect, punchy and clean, dry close mic, no music, no voice. "

def key():
    for line in (ROOT.parent.parent / ".env").read_text().splitlines():
        if line.startswith("ELEVENLABS_API_KEY="):
            return line.split("=", 1)[1].strip()

def main():
    folder = sys.argv[1]
    reg_path = ROOT / "generated.json"
    reg = json.loads(reg_path.read_text())
    (ROOT / folder).mkdir(exist_ok=True)
    for arg in sys.argv[2:]:
        head, text = arg.split("|", 1)
        name, dur = head.split("=")
        body = json.dumps({"text": PREFIX + text, "duration_seconds": float(dur), "prompt_influence": 0.6}).encode()
        out = ROOT / folder / f"{name}.mp3"
        subprocess.run(["curl", "-sf", "-X", "POST", "-H", f"xi-api-key: {key()}", "-H", "Content-Type: application/json",
                        "-d", body.decode(), "-o", str(out),
                        "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128"], check=True)
        data = out.read_bytes()
        reg[name] = {"variant": f"{folder}/{name}", "folder": folder, "text": PREFIX + text, "duration": float(dur)}
        print(name, len(data))
    reg_path.write_text(json.dumps(reg, indent=2, ensure_ascii=False))

main()
