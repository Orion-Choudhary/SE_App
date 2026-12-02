"""
Image quality validation for Willow (FR-3).
Checks blur (edge sharpness), brightness, and resolution across the full image
before sending to the OCR pipeline.
Only flags retake_required when the image is genuinely blurry or unreadable.
"""
import os

try:
    from PIL import Image
    PIL_AVAILABLE = True
except ImportError:
    PIL_AVAILABLE = False


def check_image_quality(image_path: str) -> dict:
    """
    Validate image quality for OCR suitability.

    Returns:
        {
            "ok": bool,
            "confidence": float (0.0-1.0),
            "issues": list[str],
            "suggestions": list[str]
        }
    """
    issues: list[str] = []
    suggestions: list[str] = []

    if not os.path.exists(image_path):
        return {
            "ok": False,
            "confidence": 0.0,
            "issues": ["File not found"],
            "suggestions": ["Upload a valid image file"],
        }

    file_size = os.path.getsize(image_path)
    if file_size < 2_000:
        return {
            "ok": False,
            "confidence": 0.1,
            "issues": ["Image file too small — may be corrupt or empty"],
            "suggestions": ["Take a clearer, closer photo of the ingredient panel"],
        }

    if not PIL_AVAILABLE:
        return {"ok": True, "confidence": 0.75, "issues": [], "suggestions": []}

    try:
        with Image.open(image_path) as img:
            w, h = img.size

            # Very small resolution check
            if w < 160 or h < 160:
                issues.append(f"Image resolution too low ({w}x{h} px) — text may be unreadable")
                suggestions.append("Move closer and retake the photo")

            # Sample the ENTIRE image (downscaled to 256x256 grayscale) rather than just top rows
            gray = img.convert("L").resize((256, 256))
            pixels = list(gray.getdata())
            n = len(pixels)
            if n == 0:
                return {"ok": True, "confidence": 0.70, "issues": [], "suggestions": []}

            mean_brightness = sum(pixels) / n

            # Edge sharpness across full 256x256 grid (average adjacent pixel gradient)
            edge_sum = 0
            count = 0
            for y in range(255):
                row_offset = y * 256
                for x in range(255):
                    p = pixels[row_offset + x]
                    edge_sum += abs(p - pixels[row_offset + x + 1]) + abs(p - pixels[row_offset + 256 + x])
                    count += 2
            edge_sharpness = edge_sum / count if count else 0.0

            # Global pixel variance
            variance = sum((p - mean_brightness) ** 2 for p in pixels) / n

            if mean_brightness < 25 and edge_sharpness < 4.0:
                issues.append("Image is too dark — text is not visible")
                suggestions.append("Move to a brighter area or enable torch/flash")
            elif mean_brightness > 252 and edge_sharpness < 3.5:
                issues.append("Image is severely overexposed — glare obscures text")
                suggestions.append("Avoid direct flash; use indirect lighting")
            elif edge_sharpness < 3.5 and variance < 80:
                issues.append("Image is too blurry — ingredient text is not clear")
                suggestions.append("Hold the phone steady and ensure the label is in sharp focus")

            ok = len(issues) == 0
            # Only drop confidence below 0.30 (which triggers 422 retake) when blur/clarity truly fails
            confidence = 0.20 if not ok else 0.95
            return {
                "ok": ok,
                "confidence": round(confidence, 2),
                "issues": issues,
                "suggestions": suggestions,
            }
    except Exception:
        # Never block the pipeline on a validation error
        return {"ok": True, "confidence": 0.70, "issues": [], "suggestions": []}
