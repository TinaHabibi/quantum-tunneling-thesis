# Spectral Coalescence in Spatial-Symmetry–Broken Quantum Tunneling Potentials

**Tina Habibi** · USC Viterbi School of Engineering · B.S. Electrical & Computer Engineering, 2026  
*Best Undergraduate Thesis Award, USC Viterbi School of Engineering*

---

## Overview

This repository contains the full research artifact for my undergraduate thesis in applied quantum mechanics: analytical derivations, MATLAB simulations, Mathematica notebooks, an interactive browser-based explorer, and the thesis paper and defense slides.

**Central finding:** Spectral coalescence — the merging of two distinct transmission resonances into a single peak — in multi-barrier resonant tunneling structures (RTS) arises *independently of structural symmetry*. It is a direct consequence of satisfying quantum impedance matching conditions at the central barrier. This reframes coalescence as a transport phenomenon governed by impedance, not geometry, and establishes a structural analogy between optical resolution limits (Rayleigh criterion) and mesoscopic quantum transport.

---

## Repository Structure

```
├── simulator/         # Interactive browser simulator (open in any browser — no install needed)
├── methods/
│   ├── numerics/      # MATLAB simulation and figure-generation scripts
│   └── analytics/     # Mathematica analytic derivations and closed-form results
├── paper/             # Thesis paper (LaTeX source + compiled PDF)
└── slides/            # Defense presentation
```

---

## Interactive Simulator

**`simulator/rts_coalescence_explorer_v20.html`** — open directly in any browser, no dependencies.

A real-time transmission spectrum explorer for triple-barrier RTS, implementing the full transfer matrix method (TMM) in JavaScript. You can manipulate all structural parameters and watch the physics respond instantly.

**Controls:**
- `Lb1`, `Lb2`, `Lb3` — barrier thicknesses (nm)
- `Vb1`, `Vb2`, `Vb3` — barrier heights (eV)
- `Lw1`, `Lw2` — quantum well widths (nm)
- Link toggles for symmetric sweeps (`Lb1·Lb3`, `all Lb`, `all Vb`, `Lw1·Lw2`)
- Custom sweep mode: co-vary any combination of parameters along a single slider

**Live readouts:**
- T(E) transmission spectrum
- V(x) potential profile
- |ψ|² probability density at up to two energies simultaneously
- Peak detection with coalescence/separated/resolved status badge
- ΔE between resonances (meV), T_max, and resonance energies E₁ and E₂

**To observe spectral coalescence:** Start from the Default preset. Increase `Lb2` while holding outer barriers fixed — watch two resonances approach, merge at the coalescence threshold L_th, and the transmission peak collapse. Then break symmetry by adjusting `Vb1` while compensating with `Vb2` to restore impedance matching — coalescence persists, demonstrating symmetry independence.

---

## MATLAB Scripts (`methods/numerics/`)

All scripts use the propagation-matrix (TMM) formalism. Physical constants: ħ = 1.0545715×10⁻³⁴ J·s, m₀ = 9.109382×10⁻³¹ kg, e = 1.6021764×10⁻¹⁹ C.

| Script | Description |
|---|---|
| `sym_3b_schematic.m` | Draws the schematic potential profile V(x) for a symmetric triple-barrier RTS with dimensional annotations (Lb1, Lb2, Lb3, Lw1, Lw2) |
| `tmm_schematic.m` | Diagrams the TMM for a single barrier: three-region plane-wave basis, boundary conditions at each interface, incident/reflected/transmitted wave labels |
| `log_Tmax_sym.m` | Computes and plots log₁₀(T_max) vs. central barrier thickness Lb2 for a symmetric structure; marks the coalescence threshold L_th, annotates the initially-quadratic and exponential-decay regimes, and overlays a linear fit in the exponential region |
| `log_Tmax_asym_comp.m` | Two-panel comparison of symmetric vs. asymmetric structures: (a) log₁₀(T_max) vs. Lb2, (b) max T vs. energy E. Three asymmetric cases with decreasing Lb1 and Vb1 raised to restore impedance matching — demonstrating that coalescence survives symmetry breaking |
| `Lth_cusp_fit.m` | Analyzes the coalescence threshold L_th as a function of system parameters; fits the cusp behavior near threshold |
| `Tsurf_Lth_opt.m` | Computes the transmission surface T(E, Lb2) and identifies the optimal L_th trajectory across energy |
| `psi_trans.m` | Computes and plots the wavefunction probability density |ψ(x)|² at specified energies; tracks amplitude and phase evolution across barrier and well regions |
| `psi_series.m` | Series of |ψ|² plots across a sweep of Lb2 values, used to visualize how wavefunction structure evolves through the coalescence transition |

Scripts that export figures write to a local `Figures/` subdirectory (`.pdf` and `.png`) with auto-generated LaTeX captions in `.txt` files.

---

## Key Physics

**Resonant tunneling** occurs when the incident electron energy matches a quasi-bound state of the double-well structure formed between the outer barriers, producing unity (or near-unity) transmission. In a triple-barrier system, two such resonances exist.

**Spectral coalescence** is the merging of these two resonances as the central barrier thickness Lb2 increases. The thesis shows:

1. Coalescence occurs at a threshold Lb2 = L_th where the quantum impedance matching condition is exactly satisfied at the central barrier — not because of left-right structural symmetry.
2. In the symmetric case, L_th can be derived analytically from the closed-form TMM expressions (see `log_Tmax_sym.m`).
3. In asymmetric structures, coalescence persists when Vb1 is adjusted to compensate for changes in Lb1, preserving impedance matching (see `log_Tmax_asym_comp.m`).
4. Below L_th, T_max = 1 (two resolved unity-transmission peaks). Above L_th, T_max decays exponentially with Lb2.
5. The functional form of T_max(Lb2) near threshold is initially quadratic, then exponential — analogous to the Rayleigh resolution criterion in optics.

---

## Dependencies

**MATLAB scripts:** MATLAB R2021a or later. No additional toolboxes required. `export_fig` is used for publication-quality figure export if available; scripts fall back to standard `print()` if not.

**Mathematica notebooks:** Mathematica 13+.

**Interactive simulator:** Any modern browser. No installation, no server, no dependencies — just open the `.html` file.

---

## Citation

If you use or build on this work, please cite:

> Habibi, T. (2026). *Spectral Coalescence in Spatial-Symmetry–Broken Quantum Tunneling Potentials.* Undergraduate Thesis, USC Ming Hsieh Department of Electrical and Computer Engineering, University of Southern California. Advisor: Prof. Anthony F. J. Levi.
