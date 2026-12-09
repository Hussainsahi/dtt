# Teesta Trails – Tours & Travels, Siliguri

Two single-file websites for the same client:

| Folder | Style | Notes |
|---|---|---|
| `website-2d/index.html` | Illustrated 2D (light) | Pure HTML/CSS/JS + inline SVG art. No external files except Google Fonts. |
| `website-3d/index.html` | Interactive 3D (dark, dusk) | Three.js r160 loaded from jsDelivr CDN. Real-time relief map of Siliguri, Darjeeling, Sikkim, Dooars and Bhutan with fly-to destinations and route arcs. Falls back to a static gradient if WebGL/CDN is unavailable. |

Open either `index.html` in a browser, or upload the folder to any static host (Netlify, Vercel, cPanel, GitHub Pages).

## Photos
Both sites use real photos from Wikimedia Commons (free licences: CC0, public domain, CC BY, CC BY-SA). Each photographer is credited in the footer under "Photo credits"; keep that list on the live site.
- Photos load from Wikimedia's image servers. Before launch, run `bash download-photos.sh` to save them in `img/` and host them yourself (faster and more reliable).
- Best option: replace them with the client's own trip photos (real customers, real vehicles). Just change the `PH` list / `photo()` function at the top of each script.

## Replace before going live
- Phone `+91 98000 00000` and WhatsApp number `919800000000` (const `WA` at the top of the script in each file).
- Email `hello@teestatrails.in`, office address, office hours.
- Package prices (marked as sample prices on the page).
- Brand name "Teesta Trails" if the client has a different name.
- Footer links: Privacy, Terms, Cancellation policy.

The enquiry form opens WhatsApp with the enquiry pre-filled (no backend needed).
