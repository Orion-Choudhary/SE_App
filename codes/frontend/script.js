const API_BASE = "http://127.0.0.1:5000";
const file = document.getElementById("file");
const choose = document.getElementById("choose");
const upload = document.getElementById("upload");
const uploadStatus = document.getElementById("upload-status");
const result = document.getElementById("result");
const again = document.getElementById("again");
const filename = document.getElementById("filename");
const scoreVal = document.getElementById("score-val");
const resultMeta = document.getElementById("result-meta");
const resultSummary = document.getElementById("result-summary");
const resultTags = document.getElementById("result-tags");

choose.onclick = () => file.click();
file.onchange = () => {
  if (file.files[0]) analyzeFile(file.files[0]);
};

async function analyzeFile(f) {
  const cleanName =
    f.name.replace(/\.[^/.]+$/, "").replace(/[-_]+/g, " ").replace(/\b\w/g, (c) => c.toUpperCase()) ||
    "Your product";
  uploadStatus.textContent = "Analyzing label with Gemini Vision & FSSAI rules...";
  choose.disabled = true;

  try {
    const form = new FormData();
    form.append("image", f);
    form.append("provider", "gemini");
    form.append("product_name", cleanName);

    const res = await fetch(`${API_BASE}/api/scan-and-analyze`, {
      method: "POST",
      body: form,
    });
    const data = await res.json();

    if (res.status === 422 && data.retake_required) {
      uploadStatus.textContent =
        `Retake needed (${Math.round((data.confidence || 0) * 100)}% quality): ` +
        (data.suggestions || ["Use better lighting and a flatter angle."]).join(" ");
      return;
    }
    if (!res.ok) {
      throw new Error(data.error || `Server error ${res.status}`);
    }

    const score = data.blended_score ?? data.risk_score ?? 50;
    const flagged = data.flagged || [];
    const clean = data.clean || [];
    const conf = data.confidence ?? 80;

    scoreVal.textContent = score;
    filename.textContent = data.product_name || cleanName;
    resultMeta.textContent = `${data.score_label || "WILLOW ANALYSIS"} · ${conf}% CONFIDENCE${data.fssai_number ? " · FSSAI " + data.fssai_number : ""}`;
    resultSummary.textContent = data.is_fallback
      ? `Estimated (not exact): ${data.fallback_note || "Category-level risk profile."}`
      : `${flagged.length} flagged additive(s) and ${clean.length} clean ingredient(s) detected.`;

    resultTags.innerHTML = "";
    const tags = [
      `✓ ${clean.length} Clean`,
      `${flagged.length > 0 ? "!" : "✓"} ${flagged.length} Flagged`,
      data.is_fallback ? "Estimated Profile" : `${conf}% Conf.`,
    ];
    tags.forEach((t) => {
      const span = document.createElement("span");
      span.textContent = t;
      resultTags.appendChild(span);
    });

    upload.classList.add("hidden");
    result.classList.remove("hidden");
    result.scrollIntoView({ behavior: "smooth", block: "center" });
  } catch (err) {
    uploadStatus.textContent = `Backend offline or error: ${err.message}. Start api_server.py on port 5000.`;
  } finally {
    choose.disabled = false;
  }
}

again.onclick = () => {
  file.value = "";
  uploadStatus.textContent = "or choose a photo (Good lighting · Flat label)";
  result.classList.add("hidden");
  upload.classList.remove("hidden");
};

document.querySelectorAll('a[href^="#"]').forEach((a) =>
  a.addEventListener("click", () => window.scrollTo)
);
