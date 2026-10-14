# Makes a HUD picture from one of Microsoft's Fluent 3D emoji (MIT license: ../FLUENT_EMOJI_LICENSE.txt): a 512 x 512
# transparent PNG with a thin dark outline and a soft shadow under it, the look of every StudUI.Icons picture.
# Get the emoji's 256 x 256 PNG from github.com/microsoft/fluentui-emoji (assets/<Name>/3D/<name>_3d.png), then:
#   python outline_emoji.py <emoji.png> <out.png>
# (renders with headless Chrome). Upload the result (Brice's OK) and put its id in Shared/StudUI Icons.
import os
import subprocess
import sys
import tempfile

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
INK = "#1c1a28"

src, out = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
image = "file:///" + src.replace("\\", "/")
html = f'''<!doctype html><html><head><style>html,body{{margin:0;background:transparent}}svg{{display:block}}</style>
</head><body><svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
<defs><filter id="o" x="-15%" y="-15%" width="130%" height="135%">
  <feMorphology in="SourceAlpha" operator="dilate" radius="11" result="fat"/>
  <feGaussianBlur in="fat" stdDeviation="1.2" result="fatS"/>
  <feFlood flood-color="{INK}"/><feComposite in2="fatS" operator="in" result="line"/>
  <feGaussianBlur in="fat" stdDeviation="7" result="blur"/><feOffset in="blur" dy="12" result="drop"/>
  <feFlood flood-color="{INK}" flood-opacity="0.35"/><feComposite in2="drop" operator="in" result="shadow"/>
  <feMerge><feMergeNode in="shadow"/><feMergeNode in="line"/><feMergeNode in="SourceGraphic"/></feMerge>
</filter></defs>
<image href="{image}" x="28" y="22" width="456" height="456" filter="url(#o)"/>
</svg></body></html>'''
with tempfile.TemporaryDirectory() as tmp:
    page = os.path.join(tmp, "icon.html")
    with open(page, "w") as f:
        f.write(html)
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                    "--default-background-color=00000000", "--window-size=512,512", "--screenshot=" + out,
                    "file:///" + page.replace("\\", "/")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
print(out)
