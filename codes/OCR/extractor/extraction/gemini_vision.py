"""
Vision-LLM extractor using Google's Gemini API with automatic local OCR fallback.
Implements the abstracted IngredientExtractor interface.
Extracts verbatim text only (no hallucinated health claims).
"""

import os
from pathlib import Path
from dotenv import load_dotenv

from .base import IngredientExtractor, ExtractionResult, ExtractionError
from .tesseract_ocr import TesseractExtractor

# Look for .env in current directory or extraction parent
for p in [Path(__file__).resolve().parent / ".env", Path(__file__).resolve().parent.parent / ".env"]:
    if p.exists():
        load_dotenv(p)
        break

EXTRACTION_PROMPT = (
    "You are an expert food packaging vision scanner for Indian packaged food products.\n"
    "Look at the package image and perform verbatim extraction:\n"
    "1. Find the PRODUCT title clearly visible on the pack.\n"
    "2. If an FSSAI 14-digit license number is visible (e.g. Lic. No. 10012345678901), transcribe the 14 digits.\n"
    "3. Find the INGREDIENT LIST and transcribe it EXACTLY as written as a single comma-separated line. "
    "If the pack is a single-ingredient staple (e.g. Mustard Oil, Ghee, Honey, Oats) and states the ingredient or product type, list it (e.g. Mustard Oil).\n"
    "4. If a NUTRITION INFORMATION / NUTRITION FACTS table is visible, extract ONLY the printed numeric values per 100g or 100ml into a compact single-line JSON object using these exact keys (omit or set null for any value not printed): "
    '{"calories_kcal": number|null, "carbohydrates_g": number|null, "protein_g": number|null, "total_fat_g": number|null, "saturated_fat_g": number|null, "trans_fat_g": number|null, "dietary_fibre_g": number|null, "total_sugar_g": number|null, "added_sugar_g": number|null, "sodium_mg": number|null}.\n\n'
    "Rules:\n"
    "- Only transcribe text and numbers actually visible on the package. Never guess or invent nutrition values.\n"
    "- Do not classify, judge, explain, or alter any ingredient name.\n"
    "- Output format (exact prefixes, one per line):\n"
    "PRODUCT: <product name or UNKNOWN>\n"
    "FSSAI: <14-digit number if visible or NONE>\n"
    "INGREDIENTS: <comma-separated ingredients or NONE>\n"
    "NUTRITION_JSON: <single-line JSON object or NONE>\n"
)

DEFAULT_MODEL = (
    os.environ.get("GEMINI_VISION_MODEL")
    or os.environ.get("GEMINI_ANALYSIS_MODEL")
    or os.environ.get("GEMINI_MODEL")
    or "gemini-3.5-flash-lite"
)


class GeminiVisionExtractor(IngredientExtractor):
    def __init__(self, api_key: str | None = None, model: str | None = None):
        self.api_key = api_key or os.environ.get("GEMINI_API_KEY")
        self.model = model or DEFAULT_MODEL
        self._fallback = TesseractExtractor()

    def extract(self, image_path: str) -> ExtractionResult:
        if not os.path.exists(image_path):
            raise ExtractionError(f"Image not found at {image_path}")

        # If no Gemini API key configured, gracefully use the enhanced local Tesseract extractor
        if not self.api_key:
            return self._fallback.extract(image_path)

        try:
            from google import genai
            from google.genai import types
            from PIL import Image

            client = genai.Client(api_key=self.api_key)
            with Image.open(image_path) as img:
                img.load()
                image_copy = img.copy()

            response = client.models.generate_content(
                model=self.model,
                contents=[EXTRACTION_PROMPT, image_copy],
                config=types.GenerateContentConfig(temperature=0.1),
            )
            raw_text = (response.text or "").strip()

            if not raw_text or raw_text == "NO_INGREDIENT_LIST_FOUND":
                return ExtractionResult(raw_text="", confidence=0.0, provider=f"gemini:{self.model}")

            confidence = 0.95 if "[unclear]" not in raw_text and len(raw_text) > 10 else 0.65
            return ExtractionResult(raw_text=raw_text, confidence=confidence, provider=f"gemini:{self.model}")

        except Exception as e:
            # Fall back to enhanced local Tesseract on any Gemini API failure
            try:
                res = self._fallback.extract(image_path)
                return ExtractionResult(
                    raw_text=res.raw_text,
                    confidence=res.confidence,
                    provider=f"tesseract-fallback (gemini failed: {str(e)[:80]})"
                )
            except Exception:
                raise ExtractionError(f"Extraction failed via Gemini and local fallback: {e}")