"""The real-world frame of the Koniggratz map, and the public Czech survey services it is built from.

Game coordinates are km east and km north of the frame's south-west corner. The frame is in
UTM zone 33N (EPSG:32633), so a real position converts by subtracting the corner.
Data (c) CUZK (Czech Office for Surveying, Mapping and Cadastre), open data, CC BY 4.0.
"""
import json, os, urllib.parse, urllib.request

X0, Y0 = 536000, 5559500          # south-west corner, metres east and north, EPSG:32633
W_KM, H_KM = 28, 24
CELL_M = 25                       # spacing of the height grid the rules use
AGS = "https://ags.cuzk.cz"
DMR5G = AGS + "/arcgis2/rest/services/dmr5g/ImageServer/exportImage"
ZABAGED = AGS + "/arcgis/rest/services/ZABAGED_POLOHOPIS/MapServer"
CACHE = os.environ.get("KRIEGSPIEL_MAP_CACHE", "/tmp/kriegspiel-map-cache")


def km(east_m, north_m):
    """Real position in metres -> game position in km."""
    return [round((east_m - X0) / 1000.0, 3), round((north_m - Y0) / 1000.0, 3)]


def fetch(url, params, name):
    """GET with a file cache, so a rebuild does not ask the survey's servers twice."""
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, name)
    if not os.path.exists(path):
        data = urllib.request.urlopen(url + "?" + urllib.parse.urlencode(params), timeout=300).read()
        with open(path, "wb") as f:
            f.write(data)
    return path


def ground(nx, ny, name):
    """Laser-survey ground heights (DMR 5G), ny rows of nx samples as a list of rows' arrays.

    The outermost samples lie exactly on the frame's edges; row 0 is the north edge. Asked for
    in bands of rows, because the service refuses very large images."""
    import numpy as np
    from PIL import Image
    sx, sy = W_KM * 1000.0 / (nx - 1), H_KM * 1000.0 / (ny - 1)
    north = Y0 + H_KM * 1000 + sy / 2
    bands = []
    for r0 in range(0, ny, 600):
        rows = min(600, ny - r0)
        path = fetch(DMR5G, {
            "bbox": "%f,%f,%f,%f" % (X0 - sx / 2, north - (r0 + rows) * sy, X0 + W_KM * 1000 + sx / 2, north - r0 * sy),
            "bboxSR": 32633, "imageSR": 32633, "size": "%d,%d" % (nx, rows), "format": "tiff", "pixelType": "F32",
            "interpolation": "RSP_BilinearInterpolation", "f": "image"}, "%s_%d.tif" % (name, r0))
        bands.append(np.array(Image.open(path)).astype("f4"))
    return np.vstack(bands)


def features(layer, where, name, fields="*"):
    """Features of one ZABAGED layer inside the frame, as the service's JSON."""
    path = fetch("%s/%d/query" % (ZABAGED, layer), {
        "where": where, "outFields": fields, "outSR": 32633, "inSR": 32633, "f": "json",
        "geometry": "%d,%d,%d,%d" % (X0, Y0, X0 + W_KM * 1000, Y0 + H_KM * 1000),
        "geometryType": "esriGeometryEnvelope", "maxAllowableOffset": 10}, name)
    return json.load(open(path, encoding="utf-8")).get("features", [])
