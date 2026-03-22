"""
Card Art Generator using Google Imagen 4
Generates card artwork for the Card Game and optionally uploads to Firebase Storage.

Usage:
  python generate_card_art.py --name "Fire Dragon" --category monster --rarity legendary
  python generate_card_art.py --batch cards.json --upload
  python generate_card_art.py --name "Ice Shield" --category spell --style "crystal ice magic"

Requires: GEMINI_API_KEY environment variable
"""

import argparse
import json
import os
import sys
import base64
from pathlib import Path
from datetime import datetime

try:
    from google import genai
    from google.genai import types
except ImportError:
    print("Install google-genai: pip install google-genai")
    sys.exit(1)

try:
    from PIL import Image
    import io
except ImportError:
    print("Install Pillow: pip install Pillow")
    sys.exit(1)


# Card art style presets per category
STYLE_PRESETS = {
    "monster": "fantasy creature, dramatic lighting, detailed scales/fur, powerful stance",
    "hero": "heroic character portrait, armor and weapons, confident pose, epic background",
    "spell": "magical effect, glowing runes, ethereal energy, mystical atmosphere",
}

# Rarity visual modifiers
RARITY_MODIFIERS = {
    "common": "simple background, muted colors, clean design",
    "vip": "blue energy aura, slightly glowing, polished look",
    "diamond": "purple crystalline effects, sparkling, premium feel, magical particles",
    "legendary": "golden glow, epic cinematic lighting, legendary aura, divine radiance, ultra detailed",
}

# Card dimensions (standard card ratio 2.5:3.5)
CARD_WIDTH = 512
CARD_HEIGHT = 716


def get_client():
    """Initialize the Gemini client."""
    api_key = os.environ.get("GEMINI_API_KEY")
    if not api_key:
        print("Error: GEMINI_API_KEY environment variable not set")
        print("Set it with: export GEMINI_API_KEY='your-key-here'")
        sys.exit(1)
    return genai.Client(api_key=api_key)


def build_prompt(name: str, category: str, rarity: str, description: str = "", custom_style: str = "") -> str:
    """Build an optimized prompt for card art generation."""
    style = STYLE_PRESETS.get(category, STYLE_PRESETS["monster"])
    rarity_mod = RARITY_MODIFIERS.get(rarity, RARITY_MODIFIERS["common"])

    prompt = f"""Digital fantasy card game art illustration of "{name}".
Style: {style}
Quality: {rarity_mod}
Art style: Modern minimalist card game aesthetic, clean edges, suitable for a mobile game card.
Composition: Centered subject, vertical portrait orientation for card format.
Background: Abstract themed background that complements the subject.
No text, no borders, no frames, no card UI elements — just the artwork."""

    if description:
        prompt += f"\nCharacter/item description: {description}"
    if custom_style:
        prompt += f"\nAdditional style: {custom_style}"

    return prompt


def generate_image(client, prompt: str, model: str = "imagen-4.0-fast-generate-001") -> bytes | None:
    """Generate an image using Imagen 4 or Gemini fallback."""
    # Try Imagen 4 first
    try:
        response = client.models.generate_images(
            model=model,
            prompt=prompt,
            config=types.GenerateImagesConfig(
                number_of_images=1,
                aspect_ratio="9:16",
                safety_filter_level="BLOCK_LOW_AND_ABOVE",
            ),
        )

        if response.generated_images:
            return response.generated_images[0].image.image_bytes
        else:
            print("  Warning: No images generated (may have been filtered)")
            return None

    except Exception as e:
        error_msg = str(e)
        if "paid plan" in error_msg.lower() or "upgrade" in error_msg.lower():
            print("  Imagen requires paid plan, falling back to Gemini image generation...")
            return generate_image_gemini_fallback(client, prompt)
        print(f"  Error generating image: {e}")
        return None


def generate_image_gemini_fallback(client, prompt: str) -> bytes | None:
    """Fallback: use Gemini 2.0 Flash to generate images via generateContent."""
    try:
        response = client.models.generate_content(
            model="gemini-2.5-flash-image",
            contents=f"Generate an image: {prompt}",
            config=types.GenerateContentConfig(
                response_modalities=["IMAGE", "TEXT"],
            ),
        )

        if response.candidates:
            for part in response.candidates[0].content.parts:
                if part.inline_data and part.inline_data.mime_type.startswith("image/"):
                    return part.inline_data.data
        print("  Warning: Gemini fallback returned no image")
        return None

    except Exception as e:
        print(f"  Gemini fallback error: {e}")
        return None


def save_image(image_bytes: bytes, output_path: str) -> str:
    """Save image bytes to file, resized to card dimensions."""
    img = Image.open(io.BytesIO(image_bytes))
    img = img.resize((CARD_WIDTH, CARD_HEIGHT), Image.LANCZOS)

    Path(output_path).parent.mkdir(parents=True, exist_ok=True)
    img.save(output_path, "PNG", quality=95)
    return output_path


def upload_to_firebase(image_path: str, storage_path: str, service_account_path: str = None):
    """Upload image to Firebase Storage."""
    try:
        import firebase_admin
        from firebase_admin import credentials, storage

        if not firebase_admin._apps:
            if service_account_path:
                cred = credentials.Certificate(service_account_path)
            else:
                cred = credentials.ApplicationDefault()
            firebase_admin.initialize_app(cred, {
                "storageBucket": os.environ.get("FIREBASE_STORAGE_BUCKET", "your-project.appspot.com")
            })

        bucket = storage.bucket()
        blob = bucket.blob(storage_path)
        blob.upload_from_filename(image_path, content_type="image/png")
        blob.make_public()

        print(f"  Uploaded to: {blob.public_url}")
        return blob.public_url

    except Exception as e:
        print(f"  Upload failed: {e}")
        return None


def generate_single_card(client, name: str, category: str, rarity: str,
                          description: str = "", custom_style: str = "",
                          model: str = "imagen-4-fast-generate",
                          output_dir: str = "output",
                          upload: bool = False):
    """Generate a single card art."""
    print(f"\nGenerating: {name} ({category}, {rarity})")

    prompt = build_prompt(name, category, rarity, description, custom_style)
    print(f"  Prompt: {prompt[:100]}...")

    image_bytes = generate_image(client, prompt, model)
    if not image_bytes:
        print("  FAILED: No image generated")
        return None

    # Save locally
    safe_name = name.lower().replace(" ", "_").replace("/", "_")
    filename = f"{safe_name}_{rarity}.png"
    output_path = os.path.join(output_dir, filename)
    save_image(image_bytes, output_path)
    print(f"  Saved: {output_path}")

    # Upload if requested
    if upload:
        storage_path = f"cards/generated/{filename}"
        upload_to_firebase(output_path, storage_path)

    return output_path


def generate_batch(client, cards_file: str, model: str, output_dir: str, upload: bool):
    """Generate card art from a JSON batch file."""
    with open(cards_file) as f:
        cards = json.load(f)

    print(f"Generating {len(cards)} cards...")
    results = []

    for card in cards:
        result = generate_single_card(
            client,
            name=card["name"],
            category=card.get("category", "monster"),
            rarity=card.get("rarity", "common"),
            description=card.get("description", ""),
            custom_style=card.get("style", ""),
            model=model,
            output_dir=output_dir,
            upload=upload,
        )
        results.append({"name": card["name"], "path": result})

    # Save manifest
    Path(output_dir).mkdir(parents=True, exist_ok=True)
    manifest_path = os.path.join(output_dir, "manifest.json")
    with open(manifest_path, "w") as f:
        json.dump(results, f, indent=2)
    print(f"\nManifest saved: {manifest_path}")
    print(f"Generated: {sum(1 for r in results if r['path'])}/{len(cards)} cards")


def main():
    parser = argparse.ArgumentParser(description="Generate card art using Imagen 4")
    parser.add_argument("--name", help="Card name")
    parser.add_argument("--category", choices=["monster", "hero", "spell"], default="monster")
    parser.add_argument("--rarity", choices=["common", "vip", "diamond", "legendary"], default="common")
    parser.add_argument("--description", default="", help="Card description for context")
    parser.add_argument("--style", default="", help="Custom style additions")
    parser.add_argument("--batch", help="Path to JSON file with card definitions")
    parser.add_argument("--model", default="imagen-4.0-fast-generate-001",
                       choices=["imagen-4.0-generate-001", "imagen-4.0-ultra-generate-001", "imagen-4.0-fast-generate-001"],
                       help="Imagen model to use")
    parser.add_argument("--output", default="output", help="Output directory")
    parser.add_argument("--upload", action="store_true", help="Upload to Firebase Storage")
    args = parser.parse_args()

    if not args.name and not args.batch:
        parser.error("Either --name or --batch is required")

    client = get_client()

    if args.batch:
        generate_batch(client, args.batch, args.model, args.output, args.upload)
    else:
        generate_single_card(
            client, args.name, args.category, args.rarity,
            args.description, args.style, args.model, args.output, args.upload,
        )


if __name__ == "__main__":
    main()
