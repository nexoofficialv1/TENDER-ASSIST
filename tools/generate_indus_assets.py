
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1]
logo_path = root / "assets" / "brand" / "tender_assist_logo.png"
out = root / "store" / "indus" / "generated"
out.mkdir(parents=True, exist_ok=True)

logo = Image.open(logo_path).convert("RGBA")

def square_icon(image, size, margin):
    copy = image.copy()
    target = size - (margin * 2)
    copy.thumbnail((target, target), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (size, size), "white")
    canvas.alpha_composite(copy, ((size-copy.width)//2, (size-copy.height)//2))
    return canvas

icon = square_icon(logo, 512, 32).convert("RGB")
icon.save(out / "tender-assist-icon-512.png", "PNG", optimize=True)

feature = Image.new("RGB", (1024, 500), (246, 250, 255))
draw = ImageDraw.Draw(feature)
draw.rounded_rectangle((48, 48, 976, 452), radius=38, fill=(255,255,255))
draw.ellipse((760,-80,1100,260), fill=(229,247,245))
draw.ellipse((-100,315,250,665), fill=(235,243,255))

lf = logo.copy()
lf.thumbnail((300,120), Image.Resampling.LANCZOS)
feature.paste(lf, (90,105), lf)

bold = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 48)
mid = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26)
reg = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 23)

draw.text((92,242), "Find. Check. Prepare.", font=bold, fill=(14,53,91))
draw.text((94,310), "Tender discovery • Eligibility assistance", font=mid, fill=(20,119,115))
draw.text((94,354), "Documents • Bid preparation • Direct UPI", font=reg, fill=(70,87,104))
feature.save(out / "tender-assist-feature-1024x500.png", "PNG", optimize=True)

android_res = root / "android" / "app" / "src" / "main" / "res"
sizes = {
    "mipmap-mdpi":48,
    "mipmap-hdpi":72,
    "mipmap-xhdpi":96,
    "mipmap-xxhdpi":144,
    "mipmap-xxxhdpi":192,
}
if android_res.exists():
    for folder, px in sizes.items():
        d = android_res / folder
        d.mkdir(parents=True, exist_ok=True)
        launcher = square_icon(logo, px, max(2, px//14))
        launcher.save(d / "ic_launcher.png", "PNG", optimize=True)
        launcher.save(d / "ic_launcher_round.png", "PNG", optimize=True)

print(out)
