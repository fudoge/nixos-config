(() => {
  const root = document.documentElement;
  const properties = ["--spice-button", "--spice-button-active"];
  const rgbProperties = ["--spice-rgb-button", "--spice-rgb-button-active"];
  let applied;

  async function updateAccent() {
    try {
      const response = await fetch("/caelestia-accent.json", { cache: "no-store" });
      if (!response.ok) return;

      const palette = await response.json();
      const accent = palette?.accent;
      if (palette !== null && (typeof accent !== "string" || !/^#[0-9a-f]{6}$/i.test(accent))) return;
      if (accent === applied) return;

      if (accent) {
        const rgb = accent.slice(1).match(/../g).map(channel => parseInt(channel, 16)).join(", ");
        for (const property of properties) root.style.setProperty(property, accent);
        for (const property of rgbProperties) root.style.setProperty(property, rgb);
      } else {
        for (const property of [...properties, ...rgbProperties]) {
          root.style.removeProperty(property);
        }
      }
      applied = accent;
    } catch {
      // Spotify can open before the first palette has been written.
    } finally {
      setTimeout(updateAccent, 3000);
    }
  }

  updateAccent();
})();
