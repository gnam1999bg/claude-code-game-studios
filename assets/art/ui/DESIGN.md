# Design System Strategy: The Arcane Interface

## 1. Overview & Creative North Star
The Creative North Star for this design system is **"The Living Grimoire."** 

Unlike standard mobile games that rely on flat, static panels, this system treats the UI as a magical artifact. We break the "template" look by moving away from rigid, boxed-in grids and embracing **intentional layering and light-based hierarchy**. The goal is to make the player feel they are not looking at a screen, but peering into a deep, celestial well of power. 

We achieve this through:
*   **Atmospheric Depth:** Using the dark navy base not as a flat color, but as an infinite void where elements float.
*   **Radiant Hierarchy:** Importance is signaled by light and "glow" rather than size or borders.
*   **Editorial Elegance:** High-contrast typography scales that feel like a premium fantasy chronicle rather than a spreadsheet.

---

## 2. Colors: Tonal Luminescence
Our palette moves beyond simple hex codes to define a "luminous ecosystem."

### The "No-Line" Rule
**Explicit Instruction:** Designers are prohibited from using 1px solid hex-colored borders to define sections. Boundaries must be felt, not seen. Separate content using background shifts (e.g., placing a `surface-container-high` card on a `surface` background) or via vertical breathing room from our spacing scale.

### Surface Hierarchy & Nesting
Treat the UI as a series of nested magical planes. 
*   **Base:** `surface` (#0a141e) represents the deep background.
*   **Containers:** Use `surface-container-low` for secondary navigation and `surface-container-high` for interactive card elements. 
*   **The Glass & Gradient Rule:** For floating modals or "Legendary" notifications, use **Glassmorphism**. Apply `surface-bright` at 60% opacity with a 20px backdrop blur. This allows the dark navy of the world to bleed through, maintaining "The Living Grimoire" feel.

### Signature Accents
*   **Legendary Gold:** Use `primary-container` (#ffd54f) with a radial gradient transition to `primary` (#fff5e1) for CTAs to give them a "forged" metallic soul.
*   **Rare Purple:** Use `secondary` (#faabff) for gem counts and rare card frames.
*   **VIP Light Blue:** Reserve `tertiary-fixed-dim` (#75d1ff) exclusively for status indicators and high-tier player badges.

---

## 3. Typography: The Chronicler’s Script
The typography system balances the ancient weight of fantasy with the modern clarity required for mobile legibility.

*   **Display & Headlines (Noto Serif):** These are your "Editorial" voices. Use `display-lg` for card names and `headline-md` for section titles. The serif should feel authoritative and hand-inked.
*   **Body & UI (Manrope):** Use `body-md` for lore text and `label-md` for stats. This sans-serif provides a "mechanical" contrast to the magic, ensuring the player never struggles to read a card's ability during gameplay.
*   **Intentional Asymmetry:** Don't center-align everything. Use flush-left headlines with generous `spacing-12` indents to create a sophisticated, non-template layout.

---

## 4. Elevation & Depth: Tonal Layering
In this system, "Up" is "Brighter," not "Shadowier."

*   **The Layering Principle:** Avoid drop shadows. Instead, elevate an object by moving up the surface tier. A `surface-container-highest` panel sitting on a `surface-dim` background creates a natural, soft lift.
*   **Ambient Glows:** When a "floating" effect is required for a Legendary Card, use a `primary` shadow with a 40px blur at 8% opacity. This mimics an internal magical glow rather than a physical shadow.
*   **The Ghost Border:** If a boundary is strictly required for accessibility, use the `outline-variant` token at 15% opacity. It should be a whisper of a line, barely perceived.

---

## 5. Components: Forged in Magic

### Buttons (The "Sigils")
*   **Primary:** A gradient from `primary_container` to `primary_fixed`. No border. High-gloss finish.
*   **Secondary:** `surface-container-highest` background with a `primary` text color.
*   **Tactile Feedback:** Use `rounded-md` (0.375rem) to maintain a chiseled, stone-cut feel rather than a "bubbly" mobile look.

### Cards (The "Relics")
*   **Forbid Divider Lines:** Use `spacing-4` gaps or subtle shifts from `surface-container-low` to `surface-container-high` to distinguish the card art from the ability text.
*   **Rarity Glows:** High-rarity cards use a "Glow Border"—a 2px inner-shadow set to the rarity color (`secondary` for Rare, `primary` for Legendary) with a `surface-bright` outer diffusion.

### Inputs & Fields
*   **Text Inputs:** Use `surface-container-lowest` as the base. Upon focus, the "Ghost Border" should transition to 40% opacity `tertiary` (#4FC3F7), suggesting the field is "charging" with input.

### VIP Status Chips
*   **Styling:** Use a `tertiary-container` fill with `on-tertiary-container` text. Apply a subtle horizontal shimmer animation to indicate active status.

---

## 6. Do’s and Don’ts

### Do:
*   **DO** use `spacing-16` or `spacing-20` for major section breaks to create a "premium" sense of scale.
*   **DO** layer semi-transparent gradients over background textures to create "magical depth."
*   **DO** use `notoSerif` for numbers in high-value contexts (e.g., Attack Power) to make them feel like ancient runes.

### Don't:
*   **DON'T** use 100% opaque white for text. Use `on-surface-variant` (#d0c6ae) for secondary text to keep the "dark-mode" eye strain low.
*   **DON'T** use `rounded-full` (pills) for buttons. It breaks the serious, high-fantasy tone. Stick to `rounded-md`.
*   **DON'T** use standard grey shadows. Shadows should always be a darkened tint of the background navy (#050f19) to maintain color harmony.