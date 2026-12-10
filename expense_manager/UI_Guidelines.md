# UI Design Guidelines — Expense Manager

These guidelines define the mandatory UI/UX standards for the Expense Manager Flutter application. Follow them whenever creating, modifying, or redesigning screens and components.

The existing Dashboard design and `app_theme.dart` are the primary design references. All future screens must maintain visual consistency with them.

---

## 1. Core Design Principles

- Build a modern, polished, premium-looking financial application.
- Follow the existing dark navy, teal, and cyan visual identity.
- Use gradients, subtle borders, rounded corners, and layered surfaces to create visual depth.
- Maintain a consistent glassmorphism-inspired appearance where appropriate.
- Prioritize readability, clarity, and usability over decorative effects.
- Avoid generic Material Design-looking screens that do not match the existing application.
- Do not introduce unrelated colors, typography, spacing systems, or component styles.
- Every new screen must look like it belongs to the same application as the Dashboard.

## 2. Color Scheme

Use the centralized color definitions and helpers from `app_theme.dart`.

**Never hardcode colors directly inside screens or widgets** when an equivalent theme color, palette constant, or theme helper already exists.

### Dark Mode Palette

| Purpose | Color |
|---|---|
| Background | `#061321` |
| Secondary Background | `#0B1B2B` |
| Tertiary Background | `#102438` |
| Card | `#12283A` |
| Elevated Card | `#193349` |
| Secondary Card | `#102D3D` |
| Border | `#31516A` |
| Light Border | `#3D7088` |
| Primary Text | `#F1F5F9` |
| Secondary Text | `#B6C9DC` |
| Muted Text | `#829CB2` |
| Disabled Text | `#52677B` |

### Light Mode Palette

| Purpose | Color |
|---|---|
| Background | `#F2F7FA` |
| Secondary Background | `#EAF2F6` |
| Tertiary Background | `#E1EDF2` |
| Card | `#FFFFFF` |
| Elevated Card | `#F7FBFC` |
| Secondary Card | `#EDF7F6` |
| Border | `#DCE7ED` |
| Strong Border | `#BDCFD9` |
| Primary Text | `#102A3A` |
| Secondary Text | `#526B7D` |
| Muted Text | `#8195A4` |
| Disabled Text | `#AAB9C3` |

### Semantic Colors

Use semantic colors consistently across both themes.

| Purpose | Dark Mode | Light Mode |
|---|---|---|
| Income / Success | `#34D399` | `#059669` |
| Expense / Error | `#FB7185` | `#E04460` |
| Transfer / Information | `#60A5FA` | `#2563EB` |
| Warning | `#FBBF24` | `#D97706` |

Rules:
- Green represents income, positive changes, and success.
- Red or pink represents expenses, negative changes, and errors.
- Blue represents transfers and informational elements.
- Amber represents warnings and pending attention.
- Do not use semantic colors for unrelated decorative purposes.
- Ensure sufficient contrast between text, icons, and backgrounds.

## 3. Dark Mode and Light Mode

Every screen must support both dark mode and light mode from the beginning.

Do not implement dark mode first and treat light mode as a later adjustment.

Requirements:

1. Use the active theme to determine colors.
2. Use existing helpers from `AppTheme` wherever applicable.
3. Use `Theme.of(context)` for standard theme properties such as text styles and color schemes.
4. Use theme-aware gradients and surfaces.
5. Ensure borders, dividers, icons, charts, shadows, and text remain visible in both modes.
6. Avoid hardcoded white or black backgrounds.
7. Do not assume that a color suitable for dark mode will work in light mode.
8. Do not use opacity or transparency in ways that make content unreadable in either theme.

Before considering a screen complete, inspect it in both themes.

## 4. Layout and Visual Consistency

Follow the existing Dashboard as the reference for layout, spacing, and component styling.

### General Layout

- Use a mobile-first, vertically scrollable layout.
- Use consistent horizontal screen padding, generally 16–20 px.
- Maintain consistent vertical spacing between sections.
- Avoid unnecessarily wide content areas.
- Use clear visual hierarchy between page titles, section headings, descriptions, and supporting information.
- Group related information into visually distinct sections.
- Keep layouts clean and avoid overcrowding.

### Cards and Containers

- Use rounded corners consistent with the Dashboard.
- Prefer layered surfaces over flat, plain rectangles.
- Use subtle borders to separate cards from their backgrounds.
- Apply gradients selectively to important cards and highlights.
- Use elevated surfaces for primary information.
- Avoid excessive shadows, borders, and gradients.
- Keep card padding and spacing consistent across screens.

### Gradients

- Use the existing gradients defined in `app_theme.dart`.
- Apply gradients to important elements such as:
  - Primary balance or summary cards.
  - Income and expense highlights.
  - Savings and goal progress.
  - Important actions or selected states.
- Do not add arbitrary new gradient combinations without a clear design reason.
- Make sure gradient text and icons have sufficient contrast.

### Typography

- Follow the typography defined in the application theme.
- Use consistent font sizes and weights.
- Page titles should be visually distinct from section headings.
- Use muted text for descriptions and secondary information.
- Highlight important financial values without making every number visually dominant.

## 5. Mobile-First Development — Mandatory

This application is primarily designed for mobile devices. Every screen must be designed and implemented for mobile phones first.

Do not design desktop layouts and simply shrink them to fit mobile screens.

### Mobile Layout Requirements

- Design for narrow phone widths first.
- Ensure the layout works on common Android screen sizes.
- Prevent horizontal overflow.
- Use `Expanded`, `Flexible`, `Wrap`, `LayoutBuilder`, and scrollable layouts where appropriate.
- Avoid fixed widths that can cause overflow.
- Use horizontal scrolling only when it improves usability, such as account cards or category lists.
- Ensure buttons and interactive controls have comfortable touch targets.
- Keep important actions easily accessible.
- Avoid excessively dense tables; use mobile-friendly cards or lists instead.
- Respect system status bars, navigation bars, safe areas, and keyboard insets.
- Ensure forms remain usable when the keyboard is open.
- Use responsive sizing where needed, but do not overcomplicate simple layouts.

### Screen Structure

Prefer this general structure when appropriate:

1. App bar or page header.
2. Main summary or primary information.
3. Main content sections.
4. Secondary information and supporting actions.
5. Bottom actions or navigation when required.

Do not force this structure when the screen's functionality requires a different arrangement.

### Responsive Behavior

Although mobile is the priority, avoid implementations that break on larger phones or tablets.

Use responsive layouts when necessary, but do not compromise the mobile experience to optimize for larger screens.

## 6. Reusable Components

Before creating a new component, check whether an existing reusable widget already provides the required functionality or appearance.

Reuse existing components for:

- Cards and surfaces.
- Gradient containers.
- Buttons and action elements.
- Input fields and forms.
- Section headings.
- Empty states.
- Loading indicators.
- Error states.
- Progress indicators.
- Financial amount displays.
- Status badges and labels.

If a new reusable component is necessary:

- Make it theme-aware.
- Keep its styling consistent with the application.
- Avoid duplicating existing functionality.
- Place it in the appropriate shared widgets or components directory.

Do not create unnecessary abstractions for one-off UI elements.

## 7. Financial UI Conventions

Maintain consistent visual representation of financial information.

- Income must use the income color.
- Expenses must use the expense color.
- Transfers must use the transfer color.
- Negative balances and overspending must be visually distinguishable.
- Savings and positive progress should use appropriate success colors.
- Budget warnings should use warning colors.
- Currency values must be formatted consistently.
- Important financial values should be easy to scan.
- Charts must use theme-aware labels, legends, tracks, and backgrounds.

Do not rely on color alone to communicate financial status. Include labels, icons, or supporting text where appropriate.

## 8. Icons, Charts, and Interactions

- Follow the existing icon style and sizing.
- Prefer consistent icon containers for grouped actions and indicators.
- Use charts that adapt to both themes.
- Ensure chart labels and legends remain readable.
- Use subtle animations where they improve feedback or transitions.
- Avoid excessive animation and unnecessary visual effects.
- Maintain clear pressed, selected, disabled, loading, and error states.

## 9. Functional Behavior Must Be Preserved

When redesigning an existing screen:

- Preserve all existing functionality.
- Do not modify business logic, API calls, services, repositories, models, or database behavior unless explicitly requested.
- Preserve navigation routes and callbacks.
- Preserve validation and form submission behavior.
- Preserve loading, error, empty, and refresh states.
- Preserve existing state management.
- Do not remove features to simplify the UI.
- Separate UI changes from functional changes.

When creating a new screen, integrate it with the existing architecture and conventions.

## 10. Flutter Implementation Rules

- Use the project's existing Flutter UI library and imports consistently.
- Reuse `app_theme.dart` rather than defining screen-specific theme systems.
- Keep widgets modular and maintainable.
- Avoid unnecessary deeply nested widget trees.
- Extract reusable UI sections into private or shared widgets when appropriate.
- Use `const` constructors wherever possible.
- Follow the existing naming and folder conventions.
- Do not introduce new dependencies for simple UI requirements.

<!-- ## 11. Mandatory Review Before Completing Any Screen

After implementing a screen, verify all of the following:

### Design
- [ ] Matches the existing Dashboard visual identity.
- [ ] Uses the centralized color scheme.
- [ ] Uses consistent spacing, typography, borders, and card styles.
- [ ] Uses gradients appropriately.
- [ ] Does not introduce unrelated visual styles.

### Theme
- [ ] Works correctly in dark mode.
- [ ] Works correctly in light mode.
- [ ] Text and icons have sufficient contrast.
- [ ] Cards, borders, charts, and controls adapt to the active theme.
- [ ] No unintended hardcoded light or dark colors remain.

### Mobile
- [ ] Designed for mobile-first layouts.
- [ ] No horizontal overflow on narrow screens.
- [ ] Scroll behavior works correctly.
- [ ] Buttons and controls are touch-friendly.
- [ ] Forms work with the keyboard open.
- [ ] Safe areas are respected.

### Functionality
- [ ] Existing behavior is preserved.
- [ ] Navigation works correctly.
- [ ] Loading and error states are handled.
- [ ] Empty states are handled.
- [ ] No unrelated business logic has been changed.

### Code Quality
- [ ] Existing reusable components have been considered.
- [ ] No unnecessary dependencies have been added.
- [ ] No avoidable duplicated styling exists.
- [ ] Flutter analysis reports no new errors.

--- -->

## 12. Instructions for AI Coding Agents

Whenever asked to create, modify, or redesign a screen:

1. Read this file first.
2. Inspect `app_theme.dart` and the existing Dashboard implementation.
3. Inspect existing shared widgets and related screens before creating new components.
4. Understand the existing screen's behavior and architecture.
5. Implement the requested UI using the established design system.
6. Support dark and light modes in the same implementation.
7. Design and verify the screen at mobile dimensions first.
8. Preserve existing functionality unless explicitly instructed otherwise.
9. Run Flutter analysis and address errors introduced by the changes.
10. Report any limitations or unverified behavior instead of claiming the screen is fully tested.

**These guidelines are mandatory for all future screens. Do not create a new visual design system for individual screens. Extend the existing design system only when necessary and maintain consistency across the entire application.**