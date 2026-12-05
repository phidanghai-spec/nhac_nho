# Design Tokens & Multi-Age UI Specification — Nhắc Nhở v2.0

Synthesized from the Warm Editorial Bento Dashboard & Notebook Monthly Report reference aesthetics (`taste-skill` + `design-systems`), engineered for Vietnamese typography, iPhone/iPad Apple HIG, and 3 adaptive age personas.

## 1. Color Palette (HSL-Balanced, Zero Pure-White/Black Slop)

### Light Mode — Warm Editorial Linen
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `surfaceBase` | `#FAF7F4` | Main warm ivory scaffold background |
| `surfaceCard` | `#FFFFFF` | Elevated cards with subtle warm border `#EAE2DA` |
| `bentoTodo` | `#F4EFEA` | Warm linen card for today's tasks & upcoming medications |
| `bentoCalendar` | `#EAD3CF` | Dusty blush mini month/week calendar block |
| `bentoHabits` | `#BCC4BD` | Muted sage green daily habits (Water, Meds, Sleep) |
| `bentoNotes` | `#F7F2EE` | Soft cream caregiver / quick notes card |
| `bentoGoals` | `#F1F1EF` | Cool alabaster monthly progress card |
| `inkPrimary` | `#2D2342` | Deep plum editorial headings & primary text (contrast > 12:1) |
| `inkSecondary` | `#5C5368` | Muted plum-grey subtitles (contrast > 6.5:1) |
| `accentSage` | `#6E8F6A` | Todo / Routine completion fill (`#B5C9B0` soft chip bg) |
| `accentCoral` | `#D15B56` | Medication / Critical routine accent (`#FCE8E7` soft bg) |
| `accentBlue` | `#4E7B91` | Hydration / Event accent (`#E6F1F6` soft bg) |
| `accentButter` | `#B5892E` | Meal / Nutrition warm amber (`#FBF3DC` soft bg) |
| `accentIndigo` | `#53488C` | Sleep & wind-down (`#EEEAF8` soft bg) |

### Dark Mode — Warm Charcoal Plum
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `surfaceBase` | `#16141A` | Deep warm charcoal scaffold |
| `surfaceCard` | `#211E27` | Elevated Bento surface with `#35303F` border |
| `bentoTodo` | `#26222C` | Warm plum-slate container |
| `bentoCalendar` | `#34272A` | Muted dusty rose dark container |
| `bentoHabits` | `#212C26` | Deep sage dark container |
| `inkPrimary` | `#F5F1EC` | Warm off-white text |
| `inkSecondary` | `#C4BCCB` | Soft lavender-grey muted text |

## 2. Typography & Spacing Scale (4px Base)
- **Editorial Headings:** `GoogleFonts.fraunces` (for top titles like "Hôm nay", "Báo cáo tháng", "Tủ thuốc") fallback to `Be Vietnam Pro` bold.
- **Body, Times & Medication Labels:** `GoogleFonts.beVietnamPro` with `fontFeatures: [FontFeature.tabularFigures()]` for aligned 24h clocks.
- **Radii:** `12dp` chips/inputs, `20dp` standard cards, `24dp` Bento blocks, `9999dp` pill buttons & capsule charts.
- **Spacing:** `4, 8, 12, 16, 20, 24, 32dp`.

## 3. Adaptive Experience Personas (`ExperiencePersona`)
1. **`standard` (Tiêu chuẩn — Người lớn / Sinh viên / Văn phòng):**
   - Bento Dashboard + collapsible Mini Calendar + 4-Period Visual Timeline + Smart Planner + Notebook Monthly Report (dual pie charts, bar chart, weekly dot-matrix grid, 7-day capsule pills).
2. **`seniorEasy` (Người lớn tuổi — Dễ nhìn, Ít chạm, An toàn cao):**
   - Base text scaled `>= 19sp` bold, WCAG AAA contrast (`>= 7:1`).
   - Top hero card: **"Sắp tới ngay bây giờ"** showing next medication/meal with **Pill Shape + Color visual icon** and bold meal-timing badge (e.g. `SAU ĂN SÁNG 30 PHÚT`).
   - 1-column large cards (`minHeight: 72dp`). Explicit `56dp` buttons **`ĐÃ UỐNG / ĐÃ XONG`** & **`NHẮC LẠI 15 PHÚT`** (no hidden swipe-to-delete).
   - 1-tap **"Gửi báo cáo cho con cháu"** button copying a clean daily summary for Zalo/SMS/iMessage.
3. **`kidsFun` (Trẻ em — Sinh động, Tích sao tự giác):**
   - Cheerful pastel containers (Sunny Peach `#FFE8D6`, Mint `#D8F3DC`, Sky `#D8EEFF`, Berry `#FADCE8`).
   - Gamified **Bảng Sao Tuần (Weekly Star Sticker Grid)** & encouraging Vietnamese messages (*"Tuyệt vời! Bé được +1 Ngôi sao ⭐"*).
   - Optional 4-digit **Khóa Phụ Huynh (Parent PIN)** to guard editing/deleting reminders or confirming medications marked `requiresAdultConfirm`.

## 4. Responsive iPad Layout (`>= 600dp`)
- Wrap scrollable body in centered max-width (`960dp`) or 2-column Bento layout using `LayoutBuilder` so iPhone apps running on iPad Air/Pro pass Apple App Review cleanly in both Portrait and Landscape.
