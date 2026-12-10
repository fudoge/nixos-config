(() => {
  const style = document.createElement("style");
  let applied = "";

  async function updatePalette() {
    try {
      const response = await fetch("/caelestia-accent.json", { cache: "no-store" });
      if (!response.ok) return;

      const palette = await response.json();
      if (palette === null) {
        style.remove();
        applied = "";
        return;
      }

      const colors = palette?.colors;
      if (!colors?.main || !colors.sidebar || !colors.button) return;
      const declarations = [];
      for (const [name, color] of Object.entries(colors)) {
        if (!/^[a-z-]+$/.test(name) || typeof color !== "string" || !/^#[0-9a-f]{6}$/i.test(color)) return;

        const rgb = color.slice(1).match(/../g).map(channel => parseInt(channel, 16)).join(", ");
        declarations.push(`--spice-${name}: ${color};`, `--spice-rgb-${name}: ${rgb};`);
      }

      const css = `
        :root:root { ${declarations.join("\n")} }

        .Root__nav-bar, .Root__right-sidebar, .Root__now-playing-bar {
          background-color: var(--spice-sidebar);
        }
        .main-topBar-background {
          background: linear-gradient(var(--spice-main-elevated), var(--spice-main)) !important;
        }
        .main-playButton-PlayButton, .main-playPauseButton-button {
          color: var(--spice-on-button) !important;
        }
        .main-navBar-navBarLinkActive, .main-collectionLinkButton-selected,
        .main-rootlist-rootlistItemLinkActive, .main-trackList-selected * {
          color: var(--spice-on-selected-row) !important;
        }
        .lyrics-tabBar-active, .queue-tabBar-active {
          color: var(--spice-text) !important;
        }
      `;
      if (css === applied) return;

      style.textContent = css;
      if (!style.isConnected) document.head.append(style);
      applied = css;
    } catch {
      // Spotify can open before the first palette has been written.
    } finally {
      setTimeout(updatePalette, 3000);
    }
  }

  updatePalette();
})();
