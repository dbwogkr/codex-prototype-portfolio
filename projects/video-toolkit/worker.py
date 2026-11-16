"""Run the four official local tools without shell interpolation."""
from __future__ import annotations

import argparse
import json
import os
import re
from pathlib import Path
import subprocess
import sys
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parent
BIN = ROOT / "bin"
DLL_HANDLES = []


def prepare_environment() -> Path:
    ffmpeg = next((BIN / "ffmpeg").glob("*/bin/ffmpeg.exe"), None)
    if ffmpeg is None:
        raise RuntimeError("FFmpeg 설치 파일을 찾을 수 없습니다.")
    ffdir = ffmpeg.parent
    codec_ffmpeg = next((BIN / "ffmpeg7").glob("*/bin/ffmpeg.exe"), None)
    codec_dir = codec_ffmpeg.parent if codec_ffmpeg else ffdir
    os.environ["PATH"] = os.pathsep.join([str(ffdir), str(codec_dir), str(BIN), os.environ.get("PATH", "")])
    for name, subdir in (("HF_HOME", "huggingface"), ("TORCH_HOME", "torch")):
        os.environ[name] = str(ROOT / "cache" / subdir)
    os.environ["HF_HUB_DISABLE_SYMLINKS_WARNING"] = "1"
    os.environ["MPLCONFIGDIR"] = str(ROOT / "cache" / "matplotlib")
    os.environ["USE_TF"] = "0"
    os.environ["USE_FLAX"] = "0"
    os.environ["PYTHONUTF8"] = "1"
    os.environ["PYTHONIOENCODING"] = "utf-8"
    os.environ["OMP_NUM_THREADS"] = "4"
    os.environ["MKL_NUM_THREADS"] = "4"
    if os.name == "nt":
        for directory in (ffdir, codec_dir, ROOT / "runtime" / "ai" / "Lib" / "site-packages" / "torch" / "lib"):
            if directory.exists():
                DLL_HANDLES.append(os.add_dll_directory(str(directory)))
    return ffdir


def run_command(arguments: list[str]) -> None:
    process = subprocess.Popen(arguments, shell=False, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    for raw in process.stdout:
        try:
            text = raw.decode("utf-8")
        except UnicodeDecodeError:
            text = raw.decode("cp949", errors="replace")
        text = re.sub(r"\x1b\[[0-?]*[ -/]*[@-~]", "", text)
        text = re.sub(r"\x1b\].*?(?:\x07|\x1b\\)", "", text)
        print(text, end="", flush=True)
    code = process.wait()
    if code:
        raise RuntimeError(f"도구가 오류 코드 {code}로 종료됐습니다. 위의 작업 기록을 확인하세요.")


def run_tool(tool: str, source: str, output: Path, options: dict) -> list[Path]:
    ffdir = prepare_environment()
    output.mkdir(parents=True, exist_ok=True)
    if tool != "download":
        media = Path(source).expanduser().resolve(strict=True)
        if not media.is_file():
            raise ValueError("영상 또는 음원 파일을 선택하세요.")
        source = str(media)
    if tool == "auto":
        threshold = float(options.get("threshold", -35))
        margin = float(options.get("margin", 0.2))
        if not -80 <= threshold <= -5 or not 0 <= margin <= 5:
            raise ValueError("컷 기준은 -80~-5 dB, 여유 시간은 0~5초로 입력하세요.")
        export = options.get("export", "video")
        extension = ".xml" if export == "premiere" else ".mp4"
        target = output / (media.stem + "_cut" + extension)
        arguments = [str(BIN / "auto-editor.exe"), source, "--edit", f"audio:{threshold:g}dB",
                     "--margin", f"{margin:g}s", "--output", str(target), "--no-open"]
        if export == "premiere":
            arguments.extend(["--export", "premiere"])
        run_command(arguments)
    elif tool == "whisper":
        print("자막 실행 환경을 불러오는 중입니다…", flush=True)
        import torch
        torch.set_num_threads(4)
        native_jit_load = torch.jit.load
        def unicode_jit_load(file, *args, **kwargs):
            if isinstance(file, (str, os.PathLike)) and not str(file).isascii():
                with open(file, "rb") as stream:
                    return native_jit_load(stream, *args, **kwargs)
            return native_jit_load(file, *args, **kwargs)
        torch.jit.load = unicode_jit_load
        model = options.get("model", "base")
        local_model = ROOT / "cache" / "models" / model
        model_argument = str(local_model) if (local_model / "model.bin").is_file() else model
        arguments = ["whisperx", source, "--model", model_argument,
                     "--device", "cpu", "--compute_type", "int8", "--batch_size", "1",
                     "--threads", "4", "--vad_method", "silero", "--output_format", "all",
                     "--output_dir", str(output), "--model_dir", str(ROOT / "cache" / "whisper"),
                     "--print_progress", "True"]
        if not options.get("align_words", False):
            arguments.append("--no_align")
        if options.get("language"):
            arguments.extend(["--language", options["language"]])
        if options.get("diarize"):
            token = options.get("hf_token", "").strip()
            if not token:
                raise ValueError("화자 구분에는 Hugging Face 읽기 토큰과 모델 사용 동의가 필요합니다.")
            os.environ["HF_TOKEN"] = token
            arguments.extend(["--diarize", "--hf_token", token])
        sys.argv = arguments
        print("WhisperX를 준비하는 중입니다…", flush=True)
        from whisperx.__main__ import cli
        print("음성 인식 모델을 준비하고 자막을 생성합니다. 첫 사용 시 모델을 내려받습니다.", flush=True)
        cli()
    elif tool == "demucs":
        print("음원 분리 실행 환경을 불러오는 중입니다…", flush=True)
        import torch
        torch.set_num_threads(4)
        arguments = ["-n", "htdemucs", "-d", "cpu", "--segment", "6", "-j", "1",
                     "--out", str(output)]
        if options.get("stems", "vocals") == "vocals":
            arguments.extend(["--two-stems", "vocals"])
        arguments.append(source)
        from demucs.separate import main
        main(arguments)
    elif tool == "download":
        url = urlparse(source)
        if url.scheme not in ("http", "https") or not url.hostname:
            raise ValueError("http 또는 https로 시작하는 영상 주소를 입력하세요.")
        arguments = [str(BIN / "yt-dlp.exe"), "--no-playlist", "--windows-filenames",
                     "--newline", "--ffmpeg-location", str(ffdir), "-P", str(output),
                     "-o", "%(title).150B [%(id)s].%(ext)s"]
        node = Path(r"C:\Program Files\nodejs\node.exe")
        if node.exists():
            arguments.extend(["--js-runtimes", "node:" + str(node)])
        quality = options.get("quality", "best")
        if quality == "audio":
            arguments.extend(["-x", "--audio-format", "mp3", "--audio-quality", "0"])
        elif quality == "1080":
            arguments.extend(["-f", "bv[height<=?1080][ext=mp4]+ba[ext=m4a]/b[height<=?1080][ext=mp4]/b[height<=?1080]", "--merge-output-format", "mp4"])
        else:
            arguments.extend(["-f", "bv*+ba/b", "--merge-output-format", "mkv"])
        arguments.append(source)
        run_command(arguments)
    else:
        raise ValueError("알 수 없는 도구입니다.")
    artifacts = [p for p in output.rglob("*") if p.is_file() and p.suffix.lower() not in (".log", ".part", ".ytdl") and p.stat().st_size > 0]
    if not artifacts:
        raise RuntimeError("작업은 종료됐지만 결과 파일이 생성되지 않았습니다. 작업 기록을 확인하세요.")
    return artifacts


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("tool", choices=["auto", "whisper", "demucs", "download"])
    parser.add_argument("source")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    try:
        options = json.load(sys.stdin)
        artifacts = run_tool(args.tool, args.source, args.output, options)
        print("__RESULT__:" + json.dumps({"output": str(args.output), "files": [str(p) for p in artifacts]}, ensure_ascii=False), flush=True)
        return 0
    except Exception as error:
        print(f"\n작업 실패: {error}", file=sys.stderr, flush=True)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
