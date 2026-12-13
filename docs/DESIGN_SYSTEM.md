---
version: alpha
name: "Stitch Craft System"
description: "A high-craft, anti-slop semantic design system for Google Stitch. Built to enforce functional density, structural integrity, and premium typography while preventing generic AI UI patterns."
colors:
  primary: "#111827"          # Ink Black / Core Text & Primary Actions
  primary-hover: "#1F2937"    # Dark slate hover
  primary-active: "#030712"   # Deepest ink active state
  secondary: "#4B5563"        # Cool Slate / Subdued text & secondary icons
  tertiary: "#9CA3AF"         # Muted border / Placeholder text
  accent: "#2563EB"           # Electric Blue / Interactive focus & CTA
  accent-hover: "#1D4ED8"     # Deep blue interactive hover
  accent-subtle: "#EFF6FF"    # Tinted wash for selected/active tags
  neutral-bg: "#F8FAFC"       # True off-white app canvas (cool, anti-glare)
  surface: "#FFFFFF"          # Card, modal, and panel foundations
  surface-raised: "#FFFFFF"   # Elevated elements
  border: "#E2E8F0"           # Structural dividers and container boundaries
  border-subtle: "#F1F5F9"    # Internal table/list item dividers
  success: "#05825C"          # Forest Emerald / Confirmation & positive state
  success-subtle: "#ECFDF5"   # Soft green container fill
  warning: "#AE5F05"          # Warm Amber / Cautionary alert
  warning-subtle: "#FFFBEB"   # Soft amber container fill
  danger: "#D82525"           # Crimson / Error & destructive actions
  danger-subtle: "#FEF2F2"    # Soft red container fill
  vfx-abyss: "#060D1E"        # Deep midnight navy for atmospheric VFX backdrops
  vfx-cobalt: "#173B7A"       # Rich cobalt mid-tone for atmospheric gradients
  vfx-ice: "#7DD3FC"          # Luminous cyan highlight for atmospheric horizon glow
typography:
  h1:
    fontFamily: "Inter"
    fontSize: 32px
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: -0.025em
  h2:
    fontFamily: "Inter"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: -0.02em
  h3:
    fontFamily: "Inter"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: -0.01em
  body-lg:
    fontFamily: "Inter"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 1.5
    letterSpacing: -0.01em
  body-md:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.5
  body-sm:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 1.4
  label-md:
    fontFamily: "Inter"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 1.25
  label-sm:
    fontFamily: "Inter"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: 0.02em
rounded:
  xs: "8px"                   # Thumbnail, checkbox, small tag
  sm: "12px"                  # Input field, button, chip
  md: "16px"                  # Standard card, message bubble, dropdown menu
  lg: "20px"                  # Container, modal, large card
  xl: "24px"                  # Sheet, promo card
  full: "9999px"              # Pill badges, avatars
spacing:
  xs: "4px"                   # Tight inline details, micro-padding
  sm: "8px"                   # Inner element gaps, small padding
  md: "12px"                  # Medium component padding
  lg: "16px"                  # Standard container padding, list gaps
  xl: "24px"                  # Card padding, major section spacing
  2xl: "32px"                 # Large page margins, hero gaps
  3xl: "48px"                 # Extreme editorial breathing room
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.surface}"
    rounded: "{rounded.sm}"
    padding: "10px 16px"
    fontSize: "{typography.label-md.fontSize}"
    fontWeight: "{typography.label-md.fontWeight}"
  button-secondary:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.primary}"
    borderColor: "{colors.border}"
    borderWidth: "1px"
    rounded: "{rounded.sm}"
    padding: "10px 16px"
    fontSize: "{typography.label-md.fontSize}"
    fontWeight: "{typography.label-md.fontWeight}"
  card:
    backgroundColor: "{colors.surface}"
    borderColor: "{colors.border}"
    borderWidth: "1px"
    rounded: "{rounded.md}"
    padding: "{spacing.lg}"
    boxShadow: "0 1px 2px rgba(15, 23, 42, 0.04)"
  input:
    backgroundColor: "{colors.surface}"
    borderColor: "{colors.border}"
    borderWidth: "1px"
    rounded: "{rounded.sm}"
    padding: "10px 12px"
    fontSize: "{typography.body-md.fontSize}"
    textColor: "{colors.primary}"
---
# Overview & Design Philosophy
This design specification is optimized for Google Stitch screen generation. It establishes a **high-craft, utility-first digital interface** that values editorial clarity, typographic hierarchy, and structural rigor over decorative visual noise.
### Core Principles
1. **Utility Over Decoration:** Visual hierarchy must originate from typography, contrast, and spacing—never from arbitrary background illustrations, gradient blobs, or decorative shapes.
2. **Information Density (Balanced 6/10):** Build interfaces that honor real user workflows. Avoid excessive empty space or oversized cards. Users should see relevant data, clear actions, and context without unnecessary scrolling.
3. **Intentional Hierarchy:** Every screen should have exactly **one** primary focal point (Level 1 Action), clear secondary actions, and structured metadata.
---
# Atmospheric Calibration
- **Density:** Balanced (6/10). Screens should feel crisp, functional, and organized. Tabular data, lists, and forms should use structured spacing (`{spacing.md}` to `{spacing.lg}`), not bloated whitespace.
- **Visual Variance:** Clean & Structured (2/10). Maintain horizontal and vertical grid alignment across all cards and sections. 
- **Texture & Depth:** Flat-layered. Depth is indicated through subtle 1px borders (`{colors.border}`), clean surface transitions (`{colors.neutral-bg}` to `{colors.surface}`), and soft, grounded component elevations.
---
# Color & Accessibility Rules
- **Contrast Compliance:** All text must strictly adhere to WCAG 2.1 AA requirements.
  - Body text must always use `{colors.primary}` (#111827) on white or `{colors.neutral-bg}`.
  - Secondary metadata must remain legible using `{colors.secondary}` (#4B5563). Never use light gray (#9CA3AF or lighter) for readable copy.
- **Palette Discipline:**
  - Avoid multi-colored gradients, rainbow badges, or floating colorful shapes.
  - Accent color `{colors.accent}` (#2563EB) is reserved for **active interactive elements** (primary CTA, active navigation tab, focused input, selection states).
---
# Typographic Hierarchy
Apply strict typographic scaling to create clear, scannable reading orders:
- **H1 (`{typography.h1}`):** Reserved for primary page titles and dashboard hero metrics. Max 1 per viewport.
- **H2 (`{typography.h2}`):** Section headers, primary card group titles.
- **H3 (`{typography.h3}`):** Card titles, modal titles, nested section headings.
- **Body Large (`{typography.body-lg}`):** Lead paragraphs, prominent list items, input labels.
- **Body Medium (`{typography.body-md}`):** Default body copy, table cell data, descriptions.
- **Body Small (`{typography.body-sm}`):** Captions, timestamps, secondary metadata, breadcrumbs.
- **Labels (`{typography.label-md}`, `{typography.label-sm}`):** Interactive elements, buttons, tags, table headers (uppercase with letter-spacing when appropriate).
---
# Layout & Grid Architecture
### Web & Desktop Layouts
- **Navigation:** Left-side persistent sidebar (`240px`) or top navigation bar with clear breadcrumbs.
- **Page Container:** Centered grid with `{spacing.2xl}` external margins and `{spacing.xl}` internal gaps.
- **Header Section:** Always contains breadcrumbs, Page Title (H1), metadata subtitle, and right-aligned primary/secondary actions.
- **Layout Rhythm:** Use strict 4px/8px incremental vertical rhythm.
### Mobile Layouts
- **Navigation:** Bottom navigation bar (4-5 items max) with clear label-sm text below icons, or persistent top header with back button.
- **Padding:** Continuous `{spacing.lg}` (16px) horizontal outer margins.
- **Card Spacing:** `{spacing.md}` (12px) vertical stack spacing.
---
# Component Behaviors
### 1. Buttons
- **Primary:** Filled `{colors.primary}` with white text. High contrast, distinct. Only **one** per view/form.
- **Secondary:** Bordered `{colors.border}`, background `{colors.surface}`, text `{colors.primary}`.
- **Ghost/Tertiary:** No border, transparent background, text `{colors.secondary}` or `{colors.accent}`.
- **States:** Hover should darken background slightly; focus must show a clear 2px outline of `{colors.accent}`.
### 2. Cards & Containers
- Must use `{colors.surface}`, `{colors.border}` (1px), and `{rounded.md}` (16px).
- Internal padding must be uniform `{spacing.lg}` (16px).
- Group related content inside cards; avoid nesting cards more than two levels deep.
### 3. Form Inputs
- Bordered `{colors.border}`, rounded `{rounded.sm}` (12px), background `{colors.surface}`.
- Labels always sit **above** the input in `{typography.label-md}`, never inside or inline.
- Required indicators must be a clear red asterisk `*` in `{colors.danger}`.
- Error states must turn the border to `{colors.danger}` with an error message in `{colors.danger}` below the input.
### 4. Status Badges
- Pill-shaped (`{rounded.full}`) with low-saturation backgrounds and high-contrast text:
  - **Success:** `{colors.success-subtle}` bg, `{colors.success}` text.
  - **Warning:** `{colors.warning-subtle}` bg, `{colors.warning}` text.
  - **Danger:** `{colors.danger-subtle}` bg, `{colors.danger}` text.
  - **Neutral:** `{colors.border}` bg, `{colors.secondary}` text.
---
# Anti-Patterns & Banned AI Clichés
*(Enforced anti-slop guidelines for Stitch generation)*
- ❌ **NO Floating Floating Blobs or Gradients:** Never generate background mesh gradients, abstract colorful blobs, or ungrounded wavy shapes.
- ❌ **NO Over-Rounding:** Do not make standard cards, buttons, or inputs pill-shaped unless they are badges or avatars. Keep containers at `{rounded.md}` (16px) and inputs/buttons at `{rounded.sm}` (12px).
- ❌ **NO Empty "Fake" Cards:** Every card generated must contain real functional content, concrete metrics, or actionable controls—never generic "Placeholder" or "Explore More" empty boxes.
- ❌ **NO Low-Contrast Text:** Do not generate light gray text on light gray backgrounds. All text must be legible and crisp.
- ❌ **NO Crowded Floating Actions:** Buttons must be anchored logically within containers, headers, or bottom bars—never randomly floating without contextual alignment.
- ❌ **NO Oversized Heroes:** Dashboards and internal tools must prioritize summary cards, metrics, and data grids over massive decorative banners.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
