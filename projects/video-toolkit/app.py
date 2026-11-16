"""A Korean desktop launcher for auto-editor, WhisperX, Demucs and yt-dlp."""
from __future__ import annotations

import argparse
from datetime import datetime
import json
import os
from pathlib import Path
import queue
import subprocess
import sys
import threading
import tkinter as tk
from tkinter import filedialog, messagebox, ttk
import webbrowser

ROOT = Path(sys.executable).resolve().parent if getattr(sys, "frozen", False) else Path(__file__).resolve().parent
PYTHON = ROOT / "runtime" / "ai" / "Scripts" / "python.exe"
MEDIA_TYPES = [("영상 / 음원", "*.mp4 *.mov *.mkv *.webm *.avi *.wav *.mp3 *.m4a *.flac *.ogg"), ("모든 파일", "*.*")]
TOOLS = {"auto": "자동 컷편집", "whisper": "자막 만들기", "demucs": "목소리 / BGM 분리", "download": "영상 다운로드"}


class VideoToolkit(tk.Tk):
    def __init__(self, tab="auto"):
        super().__init__()
        self.title("영상 제작 도구 — Auto-editor · WhisperX · Demucs · yt-dlp")
        self.geometry("1000x790")
        self.minsize(840, 700)
        self.option_add("*Font", ("맑은 고딕", 10))
        style = ttk.Style(self)
        if "vista" in style.theme_names():
            style.theme_use("vista")
        style.configure("TLabel", font=("맑은 고딕", 10))
        style.configure("TButton", font=("맑은 고딕", 10), padding=(10, 6))
        style.configure("TNotebook.Tab", padding=(15, 10), font=("맑은 고딕", 10))
        style.configure("Title.TLabel", font=("맑은 고딕", 21, "bold"))
        style.configure("Muted.TLabel", foreground="#586475")
        self.events = queue.Queue()
        self.process = None
        self.cancel_requested = False
        self.last_output = ROOT / "결과"
        self.last_output.mkdir(exist_ok=True)
        self.output_base = tk.StringVar(value=str(self.last_output))
        self.status = tk.StringVar(value="준비 완료 · 원하는 도구를 선택하세요")
        self.inputs = {key: tk.StringVar() for key in TOOLS}
        self.token = tk.StringVar()
        self.sensitive_token = ""
        self.buttons = []
        self._build_ui()
        self.notebook.select(list(TOOLS).index(tab))
        self.protocol("WM_DELETE_WINDOW", self.close_window)
        self.after(120, self.poll_events)

    def _build_ui(self):
        main = ttk.Frame(self, padding=22)
        main.pack(fill="both", expand=True)
        ttk.Label(main, text="영상 제작 도구", style="Title.TLabel").pack(anchor="w")
        ttk.Label(main, text="자동 컷편집부터 자막, 음원 분리, 다운로드까지 한 화면에서.", style="Muted.TLabel").pack(anchor="w", pady=(5, 14))
        ttk.Label(main, text="이 컴퓨터에 설치됨  |  CPU 사용  |  원본 파일 보존  |  결과는 작업마다 새 폴더에 저장", style="Muted.TLabel").pack(anchor="w", pady=(0, 14))
        self.notebook = ttk.Notebook(main)
        self.notebook.pack(fill="x")
        for key, title in TOOLS.items():
            panel = ttk.Frame(self.notebook, padding=18)
            self.notebook.add(panel, text=title)
            self.build_panel(panel, key)
        location = ttk.Frame(main)
        location.pack(fill="x", pady=(16, 12))
        ttk.Label(location, text="결과 저장 위치").pack(side="left", padx=(0, 10))
        ttk.Entry(location, textvariable=self.output_base).pack(side="left", fill="x", expand=True)
        ttk.Button(location, text="변경", command=self.choose_output).pack(side="left", padx=(8, 0))
        toolbar = ttk.Frame(main)
        toolbar.pack(fill="x", pady=(0, 8))
        ttk.Label(toolbar, textvariable=self.status).pack(side="left")
        self.stop_button = ttk.Button(toolbar, text="작업 중지", command=self.cancel, state="disabled")
        self.stop_button.pack(side="right")
        ttk.Button(toolbar, text="결과 폴더 열기", command=self.open_output).pack(side="right", padx=(0, 8))
        self.progress = ttk.Progressbar(main, mode="indeterminate")
        self.progress.pack(fill="x", pady=(0, 10))
        log_box = ttk.Frame(main)
        self.log = tk.Text(log_box, wrap="word", height=9, bg="#121b29", fg="#e7edf6", insertbackground="white", relief="flat", padx=12, pady=12, font=("맑은 고딕", 9), state="disabled")
        self.log.pack(side="left", fill="both", expand=True)
        scroll = ttk.Scrollbar(log_box, command=self.log.yview)
        scroll.pack(side="right", fill="y")
        self.log.configure(yscrollcommand=scroll.set)
        footer = ttk.Frame(main)
        footer.pack(side="bottom", fill="x", pady=(10, 0))
        ttk.Label(footer, text="자막·음원 분리는 길이에 따라 시간이 걸립니다. 처음 사용할 때는 AI 모델을 내려받습니다.", style="Muted.TLabel").pack(side="left")
        ttk.Button(footer, text="사용법", command=self.show_help).pack(side="right")
        log_box.pack(fill="both", expand=True)
        self.append_log("준비 완료. 위에서 도구를 고르고 영상·음원 파일 또는 다운로드 주소를 입력하세요.\n")

    def build_panel(self, panel, key):
        descriptions = {
            "auto": ("auto-editor", "소리가 작은 구간과 침묵을 자동으로 잘라 MP4 또는 Premiere 편집 파일을 만듭니다."),
            "whisper": ("WhisperX", "음성을 인식해 시간에 맞는 SRT 자막과 텍스트를 만듭니다. 한국어를 기본으로 설정했습니다."),
            "demucs": ("Demucs", "목소리와 반주를 분리하거나, 보컬·드럼·베이스·기타 소리의 네 트랙으로 나눕니다."),
            "download": ("yt-dlp", "영상 주소를 입력하면 영상 또는 MP3 음원을 결과 폴더로 내려받습니다."),
        }
        name, description = descriptions[key]
        ttk.Label(panel, text=name, font=("맑은 고딕", 13, "bold")).pack(anchor="w")
        ttk.Label(panel, text=description, wraplength=900, style="Muted.TLabel").pack(anchor="w", pady=(4, 12))
        file_row = ttk.Frame(panel)
        file_row.pack(fill="x")
        ttk.Label(file_row, text="영상 주소" if key == "download" else "입력 파일", width=10).pack(side="left")
        ttk.Entry(file_row, textvariable=self.inputs[key]).pack(side="left", fill="x", expand=True)
        if key != "download":
            ttk.Button(file_row, text="파일 선택", command=lambda: self.choose_file(key)).pack(side="left", padx=(8, 0))
        options = ttk.Frame(panel)
        options.pack(fill="x", pady=12)
        if key == "auto":
            self.threshold = tk.StringVar(value="-35")
            self.margin = tk.StringVar(value="0.2")
            self.export = tk.StringVar(value="MP4 영상")
            ttk.Label(options, text="컷 기준 (dB)").pack(side="left")
            ttk.Spinbox(options, from_=-80, to=-5, textvariable=self.threshold, width=7).pack(side="left", padx=(8, 16))
            ttk.Label(options, text="앞뒤 여유 (초)").pack(side="left")
            ttk.Spinbox(options, from_=0, to=5, increment=0.1, textvariable=self.margin, width=7).pack(side="left", padx=(8, 16))
            ttk.Combobox(options, textvariable=self.export, values=["MP4 영상", "Premiere XML"], state="readonly", width=17).pack(side="left")
            ttk.Label(panel, text="단어 ‘아’, ‘음’을 인식해서 지우는 기능은 아닙니다. 말이 잘리면 컷 기준을 낮추거나 여유 시간을 늘리세요.", style="Muted.TLabel").pack(anchor="w")
        elif key == "whisper":
            self.language = tk.StringVar(value="한국어")
            self.model = tk.StringVar(value="base — 빠른 처리")
            self.align_words = tk.BooleanVar(value=False)
            self.diarize = tk.BooleanVar(value=False)
            ttk.Label(options, text="언어").pack(side="left")
            ttk.Combobox(options, textvariable=self.language, values=["한국어", "자동 감지", "영어", "일본어", "중국어"], state="readonly", width=12).pack(side="left", padx=(8, 16))
            ttk.Label(options, text="인식 모델").pack(side="left")
            ttk.Combobox(options, textvariable=self.model, values=["small — 정확도 우선", "base — 빠른 처리", "tiny — 간단한 확인"], state="readonly", width=23).pack(side="left", padx=8)
            ttk.Checkbutton(panel, text="정밀 단어 정렬 추가 · 한국어 정렬 모델 약 1.3GB, 추가 메모리 필요", variable=self.align_words).pack(anchor="w", pady=(0, 6))
            speakers = ttk.Frame(panel)
            speakers.pack(fill="x", pady=(0, 6))
            ttk.Checkbutton(speakers, text="화자 구분 추가", variable=self.diarize, command=self.toggle_token).pack(side="left")
            ttk.Label(speakers, text="Hugging Face 읽기 토큰").pack(side="left", padx=(16, 8))
            self.token_entry = ttk.Entry(speakers, textvariable=self.token, show="●", width=26, state="disabled")
            self.token_entry.pack(side="left", fill="x", expand=True)
            ttk.Label(panel, text="화자 구분은 모델 사용 동의와 토큰이 필요합니다. 기본 자막 생성에는 계정이 필요 없습니다. 토큰은 저장하지 않습니다.", style="Muted.TLabel", wraplength=900).pack(anchor="w")
            ttk.Button(panel, text="화자 구분 모델 안내 열기", command=lambda: webbrowser.open("https://huggingface.co/pyannote/speaker-diarization-community-1")).pack(anchor="w", pady=(5, 0))
        elif key == "demucs":
            self.stems = tk.StringVar(value="목소리 + 반주 (2개)")
            ttk.Label(options, text="분리 방식").pack(side="left")
            ttk.Combobox(options, textvariable=self.stems, values=["목소리 + 반주 (2개)", "보컬·드럼·베이스·기타 (4개)"], state="readonly", width=34).pack(side="left", padx=8)
            ttk.Label(panel, text="WAV 음원으로 저장합니다. 원본의 소리 구성에 따라 일부 소리가 섞일 수 있습니다.", style="Muted.TLabel").pack(anchor="w")
        else:
            self.quality = tk.StringVar(value="최고 화질 · MKV / 원본")
            ttk.Label(options, text="저장 형식").pack(side="left")
            ttk.Combobox(options, textvariable=self.quality, values=["최고 화질 · MKV / 원본", "1080p 이하 · MP4", "음원만 · MP3"], state="readonly", width=34).pack(side="left", padx=8)
            ttk.Label(panel, text="주소 하나당 영상 하나를 저장합니다. 사이트 정책이나 로그인 필요 여부에 따라 다운로드가 제한될 수 있습니다.", style="Muted.TLabel", wraplength=900).pack(anchor="w")
        action = ttk.Frame(panel)
        action.pack(fill="x", pady=(14, 0))
        button = ttk.Button(action, text=TOOLS[key] + " 시작", command=lambda: self.start_job(key))
        button.pack(side="right")
        self.buttons.append(button)

    def toggle_token(self):
        self.token_entry.configure(state="normal" if self.diarize.get() else "disabled")

    def choose_file(self, key):
        path = filedialog.askopenfilename(title="영상 / 음원 파일 선택", filetypes=MEDIA_TYPES)
        if path:
            self.inputs[key].set(path)

    def choose_output(self):
        path = filedialog.askdirectory(title="결과 저장 폴더 선택", initialdir=self.output_base.get())
        if path:
            self.output_base.set(path)

    def gather_options(self, key):
        if key == "auto":
            threshold, margin = float(self.threshold.get()), float(self.margin.get())
            if not -80 <= threshold <= -5 or not 0 <= margin <= 5:
                raise ValueError("컷 기준은 -80~-5 dB, 여유 시간은 0~5초로 입력하세요.")
            return {"threshold": threshold, "margin": margin, "export": "premiere" if self.export.get() == "Premiere XML" else "video"}
        if key == "whisper":
            if self.diarize.get() and not self.token.get().strip():
                raise ValueError("화자 구분을 사용하려면 모델 사용에 동의한 계정의 읽기 토큰을 입력하세요.")
            return {"language": {"한국어": "ko", "자동 감지": "", "영어": "en", "일본어": "ja", "중국어": "zh"}[self.language.get()], "model": self.model.get().split(" ")[0], "align_words": self.align_words.get(), "diarize": self.diarize.get(), "hf_token": self.token.get().strip() if self.diarize.get() else ""}
        if key == "demucs":
            return {"stems": "vocals" if self.stems.get().startswith("목소리") else "all"}
        return {"quality": "audio" if self.quality.get().startswith("음원") else "1080" if self.quality.get().startswith("1080") else "best"}

    def start_job(self, key):
        if self.process is not None:
            return
        try:
            if not PYTHON.is_file():
                raise ValueError("설치된 실행 환경을 찾을 수 없습니다. VideoToolkit 폴더를 이동하지 않았는지 확인하세요.")
            source = self.inputs[key].get().strip()
            if not source:
                raise ValueError("영상 주소를 입력하세요." if key == "download" else "입력 파일을 선택하세요.")
            if key != "download" and not Path(source).is_file():
                raise ValueError("입력 파일이 존재하지 않습니다.")
            options = self.gather_options(key)
            base = Path(self.output_base.get()).expanduser().resolve()
            output = base / (key + "_" + datetime.now().strftime("%Y%m%d_%H%M%S_%f"))
            output.mkdir(parents=True)
            self.sensitive_token = options.get("hf_token", "")
            self.last_output = output
            self.cancel_requested = False
            env = os.environ.copy()
            env.update({"PYTHONUTF8": "1", "PYTHONIOENCODING": "utf-8"})
            self.process = subprocess.Popen([str(PYTHON), "-u", str(ROOT / "worker.py"), key, source, str(output)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace", env=env, cwd=str(ROOT), creationflags=subprocess.CREATE_NO_WINDOW | subprocess.CREATE_NEW_PROCESS_GROUP)
            self.process.stdin.write(json.dumps(options, ensure_ascii=False))
            self.process.stdin.close()
            for button in self.buttons:
                button.configure(state="disabled")
            self.stop_button.configure(state="normal")
            self.status.set(TOOLS[key] + " 진행 중…")
            self.progress.start(12)
            self.append_log(f"\n{'─' * 45}\n{TOOLS[key]} 시작\n결과 폴더: {output}\n")
            threading.Thread(target=self.read_process, args=(self.process, output), daemon=True).start()
        except Exception as error:
            messagebox.showerror("입력 확인", str(error))

    def read_process(self, process, output):
        result = None
        with (output / "작업기록.log").open("w", encoding="utf-8") as log:
            for line in process.stdout:
                if self.sensitive_token:
                    line = line.replace(self.sensitive_token, "[토큰 숨김]")
                if line.startswith("__RESULT__:"):
                    result = json.loads(line[len("__RESULT__:"):])
                    continue
                log.write(line)
                log.flush()
                self.events.put(("line", line))
        code = process.wait()
        self.events.put(("done", (code, result)))

    def poll_events(self):
        try:
            while True:
                event, value = self.events.get_nowait()
                if event == "line":
                    self.append_log(value)
                else:
                    code, result = value
                    self.process = None
                    self.progress.stop()
                    self.stop_button.configure(state="disabled")
                    for button in self.buttons:
                        button.configure(state="normal")
                    if self.cancel_requested:
                        self.status.set("작업을 중지했습니다")
                        self.append_log("\n작업 중지. 이미 만들어진 파일은 결과 폴더에 남아 있습니다.\n")
                    elif code == 0 and result:
                        self.status.set(f"완료 · 결과 파일 {len(result['files'])}개")
                        self.append_log("\n완료! ‘결과 폴더 열기’로 파일을 확인하세요.\n")
                    else:
                        self.status.set("작업 실패 · 아래 기록을 확인하세요")
                        messagebox.showerror("작업 실패", "작업을 완료하지 못했습니다. 작업 기록의 마지막 오류를 확인하세요.\n결과 폴더의 작업기록.log에도 기록이 남아 있습니다.")
                    self.sensitive_token = ""
        except queue.Empty:
            pass
        self.after(120, self.poll_events)

    def append_log(self, text):
        self.log.configure(state="normal")
        self.log.insert("end", text)
        self.log.see("end")
        self.log.configure(state="disabled")

    def cancel(self):
        if self.process is not None and self.process.poll() is None:
            self.cancel_requested = True
            self.status.set("작업 중지 중…")
            subprocess.run([str(Path(os.environ.get("WINDIR", r"C:\Windows")) / "System32" / "taskkill.exe"), "/PID", str(self.process.pid), "/T", "/F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=subprocess.CREATE_NO_WINDOW, check=False)

    def open_output(self):
        self.last_output.mkdir(parents=True, exist_ok=True)
        os.startfile(str(self.last_output))

    def show_help(self):
        messagebox.showinfo("사용법", "1. 위에서 원하는 도구를 선택합니다.\n2. ‘파일 선택’으로 영상·음원을 고르거나 주소를 붙여 넣습니다.\n3. 설정을 확인하고 ‘시작’을 누릅니다.\n4. 완료 후 ‘결과 폴더 열기’를 누릅니다.\n\n원본 파일은 수정하지 않습니다.\nAI 모델은 첫 실행 때 인터넷에서 내려받습니다.\n화자 구분만 Hugging Face 토큰과 모델 사용 동의가 필요합니다.\n\n자세한 설명: VideoToolkit 폴더의 사용법.md")

    def close_window(self):
        if self.process is not None and self.process.poll() is None:
            if not messagebox.askyesno("작업 진행 중", "작업을 중지하고 프로그램을 닫을까요?"):
                return
            self.cancel()
        self.destroy()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--tab", choices=list(TOOLS), default="auto")
    args = parser.parse_args()
    VideoToolkit(args.tab).mainloop()
