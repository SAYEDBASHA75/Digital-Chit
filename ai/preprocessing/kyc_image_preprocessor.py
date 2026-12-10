"""
kyc_image_preprocessor.py
==========================
Extracts hand-engineered quality features from a KYC document image.
Used by both the training pipeline (on synthetic/real images) and the
inference server (on live uploads).

No external AI APIs are called. All processing is local using OpenCV and NumPy.

Functions
---------
extract_quality_features(image_input)
    Returns a dict of numeric features for the quality classifier.

extract_ela_features(image_input)
    Returns Error Level Analysis features for the tampering detector.

extract_hog_features(image_input)
    Returns a flattened HOG descriptor for the duplicate similarity model.

compute_phash(image_input)
    Returns a 64-bit perceptual hash string.
"""

import io
import base64
import hashlib
from pathlib import Path

import cv2
import numpy as np
from PIL import Image


# ── Helpers ──────────────────────────────────────────────────────────────────

def _load_image(image_input) -> np.ndarray:
    """
    Accept any of:
      - file path (str / Path)
      - raw bytes
      - base64-encoded string (with or without data-URI prefix)
    Returns a BGR numpy array (uint8).
    """
    if isinstance(image_input, (str, Path)):
        path = str(image_input)
        if path.startswith("data:"):
            # data URI
            _, encoded = path.split(",", 1)
            raw = base64.b64decode(encoded)
            arr = np.frombuffer(raw, dtype=np.uint8)
            return cv2.imdecode(arr, cv2.IMREAD_COLOR)
        return cv2.imread(path)

    if isinstance(image_input, (bytes, bytearray)):
        arr = np.frombuffer(image_input, dtype=np.uint8)
        return cv2.imdecode(arr, cv2.IMREAD_COLOR)

    if isinstance(image_input, str):
        # bare base64
        try:
            raw = base64.b64decode(image_input)
            arr = np.frombuffer(raw, dtype=np.uint8)
            return cv2.imdecode(arr, cv2.IMREAD_COLOR)
        except Exception:
            pass

    raise ValueError(f"Unsupported image_input type: {type(image_input)}")


def _to_gray(bgr: np.ndarray) -> np.ndarray:
    return cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)


# ── Feature Extraction ────────────────────────────────────────────────────────

def extract_quality_features(image_input) -> dict:
    """
    Returns a dictionary of image quality features.
    Feature names must match those used during training.
    """
    bgr  = _load_image(image_input)
    gray = _to_gray(bgr)
    h, w = gray.shape

    # 1. Blur — Laplacian variance (higher = sharper)
    laplacian_var = float(cv2.Laplacian(gray, cv2.CV_64F).var())

    # 2. Brightness
    mean_brightness = float(gray.mean())
    brightness_std  = float(gray.std())

    # 3. Edge density — Canny edges / total pixels
    edges       = cv2.Canny(gray, 50, 150)
    edge_density = float(edges.sum() / 255) / (h * w)

    # 4. Aspect ratio
    aspect_ratio = w / h if h > 0 else 1.0

    # 5. Noise level — absolute diff between original and Gaussian-blurred
    blurred     = cv2.GaussianBlur(gray, (5, 5), 0)
    noise_level = float(cv2.absdiff(gray, blurred).mean())

    # 6. Contrast ratio — Michelson contrast
    p_min = float(gray.min())
    p_max = float(gray.max())
    contrast_ratio = (p_max - p_min) / (p_max + p_min + 1e-6)

    # 7. Dark / bright pixel ratios
    dark_pixel_ratio   = float((gray < 50).sum())  / (h * w)
    bright_pixel_ratio = float((gray > 220).sum()) / (h * w)

    # 8. Border crop score — fraction of border rows/cols that are mostly white/black
    border_w = max(1, int(min(h, w) * 0.03))
    borders  = np.concatenate([
        gray[:border_w, :].flatten(),
        gray[-border_w:, :].flatten(),
        gray[:, :border_w].flatten(),
        gray[:, -border_w:].flatten(),
    ])
    border_extreme = ((borders < 20) | (borders > 235)).sum() / len(borders)
    border_crop_score = float(border_extreme)

    return {
        "laplacian_var":      laplacian_var,
        "mean_brightness":    mean_brightness,
        "brightness_std":     brightness_std,
        "edge_density":       edge_density,
        "aspect_ratio":       aspect_ratio,
        "noise_level":        noise_level,
        "contrast_ratio":     contrast_ratio,
        "dark_pixel_ratio":   dark_pixel_ratio,
        "bright_pixel_ratio": bright_pixel_ratio,
        "border_crop_score":  border_crop_score,
    }


def extract_ela_features(image_input, quality: int = 90) -> dict:
    """
    Error Level Analysis (ELA) features for tampering detection.
    Saves at a reduced JPEG quality and measures pixel-level error amplitudes.

    Returns a dict of aggregate ELA statistics.
    """
    bgr = _load_image(image_input)
    # Encode to JPEG at `quality` and decode back
    _, enc = cv2.imencode(".jpg", bgr, [cv2.IMWRITE_JPEG_QUALITY, quality])
    decoded = cv2.imdecode(enc, cv2.IMREAD_COLOR)

    ela    = cv2.absdiff(bgr.astype(np.float32), decoded.astype(np.float32))
    ela_u8 = ela.clip(0, 255).astype(np.uint8)
    ela_gray = cv2.cvtColor(ela_u8, cv2.COLOR_BGR2GRAY)

    h, w    = ela_gray.shape
    flat    = ela_gray.flatten().astype(float)

    # Regional statistics — split into a 3×3 grid
    region_means = []
    for ry in range(3):
        for rx in range(3):
            r = ela_gray[ry*h//3:(ry+1)*h//3, rx*w//3:(rx+1)*w//3]
            region_means.append(float(r.mean()))

    return {
        "ela_mean":           float(flat.mean()),
        "ela_std":            float(flat.std()),
        "ela_max":            float(flat.max()),
        "ela_p95":            float(np.percentile(flat, 95)),
        "ela_high_ratio":     float((flat > 15).sum()) / len(flat),
        "ela_region_std":     float(np.std(region_means)),
        "ela_region_max":     float(max(region_means)),
        "ela_region_range":   float(max(region_means) - min(region_means)),
    }


def extract_hog_features(image_input, size: int = 128) -> np.ndarray:
    """
    HOG (Histogram of Oriented Gradients) descriptor for similarity matching.
    Uses a manual numpy implementation so it works with any OpenCV version.
    Returns a 1-D float32 array of length 8100 (matches the PCA training dim).
    """
    bgr     = _load_image(image_input)
    gray    = _to_gray(bgr)
    resized = cv2.resize(gray, (size, size)).astype(np.float32)

    # Compute gradients
    gx = cv2.Sobel(resized, cv2.CV_32F, 1, 0, ksize=1)
    gy = cv2.Sobel(resized, cv2.CV_32F, 0, 1, ksize=1)
    magnitude = np.sqrt(gx**2 + gy**2)
    angle     = np.arctan2(gy, gx) * (180.0 / np.pi) % 180.0  # unsigned

    n_bins   = 9
    cell_sz  = 8
    n_cells  = size // cell_sz   # 16 cells per side

    # Build per-cell histograms
    cell_hists = np.zeros((n_cells, n_cells, n_bins), dtype=np.float32)
    bin_width  = 180.0 / n_bins
    for cy in range(n_cells):
        for cx in range(n_cells):
            m_patch = magnitude[cy*cell_sz:(cy+1)*cell_sz, cx*cell_sz:(cx+1)*cell_sz]
            a_patch = angle[cy*cell_sz:(cy+1)*cell_sz,     cx*cell_sz:(cx+1)*cell_sz]
            for b in range(n_bins):
                lo = b * bin_width
                hi = lo + bin_width
                mask = (a_patch >= lo) & (a_patch < hi)
                cell_hists[cy, cx, b] = m_patch[mask].sum()

    # Block normalisation (2×2 cells, stride 1 cell) — 15×15×4×9 = 8100
    block_size  = 2  # cells
    stride      = 1  # cells
    n_bx = (n_cells - block_size) // stride + 1  # 15
    n_by = (n_cells - block_size) // stride + 1  # 15
    descriptor_parts = []
    eps = 1e-5
    for by in range(n_by):
        for bx in range(n_bx):
            block = cell_hists[by:by+block_size, bx:bx+block_size, :].flatten()
            norm  = np.linalg.norm(block)
            block = block / (norm + eps)
            descriptor_parts.append(block)

    descriptor = np.concatenate(descriptor_parts).astype(np.float32)
    # Final L2 normalise
    norm = np.linalg.norm(descriptor)
    if norm > 0:
        descriptor = descriptor / norm
    return descriptor


def compute_phash(image_input, hash_size: int = 8) -> str:
    """
    Perceptual hash (pHash) of an image.
    Returns a hex string of length hash_size**2 // 4.
    """
    bgr  = _load_image(image_input)
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    # Resize to hash_size * 4 to allow DCT
    small = cv2.resize(gray, (hash_size * 4, hash_size * 4))

    # DCT-based hash (simplified)
    dct_full  = cv2.dct(small.astype(np.float32))
    dct_low   = dct_full[:hash_size, :hash_size]
    median_val = float(np.median(dct_low))

    bits = (dct_low > median_val).flatten()
    # Pack bits into hex
    packed = int("".join(str(int(b)) for b in bits), 2)
    return f"{packed:0{hash_size * hash_size // 4}x}"


def hamming_distance(hash1: str, hash2: str) -> int:
    """Bit-level Hamming distance between two pHash hex strings."""
    int1 = int(hash1, 16)
    int2 = int(hash2, 16)
    xor  = int1 ^ int2
    return bin(xor).count("1")


def phash_similarity(hash1: str, hash2: str) -> float:
    """
    Returns similarity in [0, 1].
    1.0 = identical, 0.0 = completely different.
    """
    n_bits = len(hash1) * 4
    dist   = hamming_distance(hash1, hash2)
    return max(0.0, 1.0 - dist / n_bits)
