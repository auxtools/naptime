import subprocess
import time
from pathlib import Path

SITE = "https://naptime.sohpea.dev/"


def verify(pages):
    latest = next(path for path, content in pages.items()
                  if path.startswith("/history/") and content == pages["/index.html"])
    paths = ["/index.html", "/history/index.html", latest]
    pending = {SITE + path[1:].removesuffix("index.html").removesuffix(".html"): pages[path]
               for path in paths}
    for _ in range(48):
        for url in list(pending):
            live = subprocess.run(["curl", "-fsSL", "--max-time", "10", url], stdout=subprocess.PIPE)
            if live.returncode == 0 and live.stdout == pending[url]:
                print("Verified", url)
                del pending[url]
        if not pending:
            return
        time.sleep(15)
    raise RuntimeError("Unexpected site content at " + ", ".join(pending))


if __name__ == "__main__":
    root = Path("site")
    verify({"/" + path.relative_to(root).as_posix(): path.read_bytes()
            for path in root.rglob("*.html")})
