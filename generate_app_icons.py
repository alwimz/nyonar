#!/usr/bin/env python3
import os
from PIL import Image, ImageDraw

def create_icon(src_img, size, bg_color=(255, 255, 255, 255), padding_ratio=0.15, rounded_radius=0.25):
    # Create canvas
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)
    
    # Draw rounded rectangle background
    radius = int(size * rounded_radius)
    draw.rounded_rectangle([(0, 0), (size - 1, size - 1)], radius=radius, fill=bg_color)
    
    # Scale and center logo
    inner_size = int(size * (1 - padding_ratio * 2))
    logo_copy = src_img.copy()
    logo_copy.thumbnail((inner_size, inner_size), Image.Resampling.LANCZOS)
    
    offset_x = (size - logo_copy.width) // 2
    offset_y = (size - logo_copy.height) // 2
    
    canvas.paste(logo_copy, (offset_x, offset_y), logo_copy)
    return canvas

def create_adaptive_foreground(src_img, size):
    # Android adaptive icons are 108dp, safe zone is 72dp (inner 66.6%)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    inner_size = int(size * 0.65)
    logo_copy = src_img.copy()
    logo_copy.thumbnail((inner_size, inner_size), Image.Resampling.LANCZOS)
    
    offset_x = (size - logo_copy.width) // 2
    offset_y = (size - logo_copy.height) // 2
    canvas.paste(logo_copy, (offset_x, offset_y), logo_copy)
    return canvas

def main():
    src_path = "mobile/assets/images/logo.png"
    if not os.path.exists(src_path):
        print(f"Error: {src_path} not found")
        return

    src = Image.open(src_path).convert("RGBA")

    # Android launcher densities
    densities = {
        "mdpi": 48,
        "hdpi": 72,
        "xhdpi": 96,
        "xxhdpi": 144,
        "xxxhdpi": 192,
    }

    adaptive_sizes = {
        "mdpi": 108,
        "hdpi": 162,
        "xhdpi": 216,
        "xxhdpi": 324,
        "xxxhdpi": 432,
    }

    res_dir = "mobile/android/app/src/main/res"

    for d, s in densities.items():
        folder = os.path.join(res_dir, f"mipmap-{d}")
        os.makedirs(folder, exist_ok=True)
        
        # Standard icon
        icon = create_icon(src, s, padding_ratio=0.12, rounded_radius=0.22)
        icon.save(os.path.join(folder, "ic_launcher.png"), "PNG")
        
        # Round icon
        round_icon = create_icon(src, s, padding_ratio=0.18, rounded_radius=0.5)
        round_icon.save(os.path.join(folder, "ic_launcher_round.png"), "PNG")

        # Adaptive foreground
        fg = create_adaptive_foreground(src, adaptive_sizes[d])
        fg.save(os.path.join(folder, "ic_launcher_foreground.png"), "PNG")
        print(f"Generated Android {d} icons ({s}x{s} & adaptive {adaptive_sizes[d]}x{adaptive_sizes[d]})")

    # Setup colors.xml for adaptive background
    values_dir = os.path.join(res_dir, "values")
    os.makedirs(values_dir, exist_ok=True)
    colors_xml = os.path.join(values_dir, "colors.xml")
    with open(colors_xml, "w") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">#FFFFFF</color>\n</resources>\n')

    # Setup mipmap-anydpi-v26
    anydpi_dir = os.path.join(res_dir, "mipmap-anydpi-v26")
    os.makedirs(anydpi_dir, exist_ok=True)
    
    with open(os.path.join(anydpi_dir, "ic_launcher.xml"), "w") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@color/ic_launcher_background"/>\n    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')
        
    with open(os.path.join(anydpi_dir, "ic_launcher_round.xml"), "w") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n    <background android:drawable="@color/ic_launcher_background"/>\n    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')

    # Web icons
    web_dir = "mobile/web/icons"
    os.makedirs(web_dir, exist_ok=True)
    create_icon(src, 192, padding_ratio=0.1, rounded_radius=0.2).save(os.path.join(web_dir, "Icon-192.png"), "PNG")
    create_icon(src, 512, padding_ratio=0.1, rounded_radius=0.2).save(os.path.join(web_dir, "Icon-512.png"), "PNG")
    create_icon(src, 64, padding_ratio=0.08, rounded_radius=0.2).save("mobile/web/favicon.png", "PNG")
    print("Generated Web icons & favicon")

    print("All app launcher icons successfully created!")

if __name__ == "__main__":
    main()
