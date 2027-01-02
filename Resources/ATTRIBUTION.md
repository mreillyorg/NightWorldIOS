# Geographic data
Made with Natural Earth. Free vector and raster map data at naturalearthdata.com.

- Dataset: Natural Earth 1:110m physical land polygons (`ne_110m_land.geojson`).
- Original: https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_land.geojson
- Terms: https://www.naturalearthdata.com/about/terms-of-use/
- Retrieved 2026-12-31. Natural Earth expressly places its map data in the public domain.
- Bundled `land.json` strips feature properties, flattens Polygon/MultiPolygon features into a polygon array, retains interior rings, and rounds coordinates to five decimal places. It is not a source of precise navigation data.
- Shape: polygon → ring → coordinate → [longitude, latitude]. 127 polygons / 5,143 coordinate pairs. Both app and widget bundle the same offline file.
- City coordinates are approximate city centers; IANA zone identifiers are resolved locally using the OS database.

The app icon is an original design using the same public-domain land geometry.

SHA-256 of downloaded GeoJSON: `9e0729ee253ca7d7a5c4ae9395fb1902264c5377c52e224d13dd85010e2835d9`.
SHA-256 of bundled coordinate JSON: `324b05a5fc286bb5a584defb0f52cdd76c80047960bb3d0b04ac00252e439ab8`.
