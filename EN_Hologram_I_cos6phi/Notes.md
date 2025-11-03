# Project Notes: SLM Hologram Design

## Project Objective

<img src="./assets/Model_target.jpg" alt="Model_target" style="zoom:80%;" />

Generate an appropriate SLM hologram to produce an intensity pattern $I \propto \cos^2(3\phi)$ on the CCD plane (electric field $E \propto \cos(3\phi)$)

## Optical System Specifications

### Light Source

- Type: Gaussian parallel beam
- Beam waist: $w \approx 1$ mm

### SLM Parameters

- Resolution: 1920 × 1080 pixels
- Pixel pitch: 8 μm
- Phase depth: 8-bit (0-255)
- Active area: 15.36 mm × 8.64 mm

### 4f System

- Lens focal length: $f = 300$ mm
- SLM position: Front focal plane
- CCD position: Back focal plane
- Configuration: Standard Fourier transform optical system

### Target Location

- Target spot position on CCD: $(x, y) = (2, -2)$ mm

---

## Detailed Project Requirements

### Target Pattern

Generate a **six-petal flower pattern** at position $(2, -2)$ mm on the CCD plane:

- **Intensity distribution**: $I(\theta) \propto \cos^2(3\theta)$
- **Electric field representation**: $E(\theta) \propto \cos(3\theta) = |\cos(3\theta)| \cdot e^{i\phi(\theta)}$
  - Amplitude: $A(\theta) = |\cos(3\theta)|$
  - Phase: $\phi(\theta) = \begin{cases} 0 & \text{if } \cos(3\theta) \geq 0 \\ \pi & \text{if } \cos(3\theta) < 0 \end{cases}$
- **Angular definition**: $\theta$ is the polar angle from the spot center, with $\theta=0$ aligned to the +x axis

### Implementation Strategy

Using a phase-only SLM, implement through three modules:

1. **Grating design**: Linear phase grating to shift the pattern to the target position
2. **Phase modulation**: Binary phase modulation for electric field sign ($0$ or $\pi$)
3. **Amplitude modulation**: Checkerboard encoding to realize the $|\cos(3\theta)|$ amplitude distribution

---

## I. Grating Design (Phase Grating)

### Objective

Diffract the light spot from the SLM center to the target position $(x_{target}, y_{target}) = (2, -2)$ mm on the CCD plane.

### Theory

![Wave vector calculation diagram](./assets/kx_cal.jpg)

In a 4f system, a linear phase grating on the SLM produces a lateral displacement of the beam at the back focal plane (CCD):
$$\phi_{grating}(x', y') = k_x x' + k_y y'$$

The displacement relationship is given by:
$$k_x = k \frac{x_0}{f}, \quad k_y = k \frac{y_0}{f}$$

where $k = \frac{2\pi}{\lambda}$ is the wave number and $(x_0, y_0)$ are the target position coordinates.

### Parameter Calculations

**Known Parameters**:

- Wavelength: $\lambda = 633$ nm, wave number: $k = \frac{2\pi}{\lambda} = 9929.9$ rad/mm
- Focal length: $f = 300$ mm
- Target position: $(x_0, y_0) = (2, -2)$ mm

**Required Wave Vector Components**:
$$k_x = k \frac{x_0}{f} = 9929.9 \times \frac{2}{300} = 66.16 \text{ rad/mm}$$

$$k_y = k \frac{y_0}{f} = 9929.9 \times \frac{-2}{300} = -66.16 \text{ rad/mm}$$

**Grating Period** (in SLM plane):

X-direction period:
$$T_x = \frac{2\pi}{|k_x|} = \frac{2\pi}{66.16} = 95.0 \text{ μm} = 11.88 \text{ pixels}$$

Y-direction period:
$$T_y = \frac{2\pi}{|k_y|} = \frac{2\pi}{66.16} = 95.0 \text{ μm} = 11.88 \text{ pixels}$$

**Pixelization Optimization**:

Since the SLM pixel count must be an integer, we adopt the nearest integer period:
$$T_x^{pixel} = T_y^{pixel} = 12 \text{ pixels}$$

This leads to a slight adjustment in the actual wave vector components:
$$k_x^{actual} = \frac{2\pi}{12 \times 8\mu m} = \frac{2\pi}{96\mu m} = 65.45 \text{ rad/mm}$$
$$k_y^{actual} = -65.45 \text{ rad/mm}$$

The corresponding actual spot position becomes:
$$x_{actual} = \frac{\lambda f}{2\pi} k_x^{actual} = \frac{k_x^{actual}}{k} \cdot f = \frac{65.45}{9929.9} \times 300 = 1.979 \text{ mm}$$
$$y_{actual} = -1.979 \text{ mm}$$

**Deviation Analysis**:

- Target position: $(2.000, -2.000)$ mm
- Actual position: $(1.979, -1.979)$ mm
- Position error: $\Delta r = 0.021$ mm = 21 μm (≈ 0.5 SLM pixel projection)
- Relative error: $\frac{\Delta r}{r_0} = \frac{0.021}{\sqrt{2} \times 2} \times 100\% = 0.74\%$

**Conclusion**: The pixelization-induced error is negligible (< 1%) and acceptable.

Grating orientation: Along $(1, -1)$ direction (45° downward-right), with fringes along $(1, 1)$ direction.

### Mathematical Expression

$$\phi_{grating}(x', y') = 66.16 \cdot x' - 66.16 \cdot y' \quad \text{(units: mm)}$$

Or in pixel coordinates $(i, j)$ (pixel size 8 μm):
$$\phi_{grating}(i, j) = k_x \cdot 8\mu m \cdot i + k_y \cdot 8\mu m \cdot j = \frac{2\pi}{8.40}(i - j)$$

### Implementation Results

#### Theoretical vs. Pixelated Version

| Theoretical Version | Pixelated Version |
|:------------------:|:-----------------:|
| ![Theoretical grating pattern](./data/grating_theory.png) | ![Pixelated grating pattern](./data/grating_actual.png) |
| **Theoretical Version** (grating_theory.png) | **Pixelated Version** (grating_actual.png) |
| Period: 11.88 pixels \| Position: (2.000, -2.000) mm | Period: 12 pixels \| Position: (1.979, -1.979) mm |
| ✓ Smooth without artifacts \| ⚠️ Non-integer period | ⚠️ Possible minor artifacts \| ✓ Integer period (practical) |

---

## II. Phase Modulation (Sign Pattern)

### Objective

Implement sign modulation of the electric field to achieve $E(\theta) = \cos(3\theta)$

### Theoretical Basis

The electric field $\cos(3\theta)$ can be decomposed into:
$$\cos(3\theta) = |\cos(3\theta)| \cdot \text{sign}(\cos(3\theta))$$

where the sign function is represented through phase:
$$\text{sign}(\cos(3\theta)) = e^{i\phi_{sign}(\theta)}$$
$$\phi_{sign}(\theta) = \begin{cases}
0 & \text{if } \cos(3\theta) \geq 0 \\
\pi & \text{if } \cos(3\theta) < 0
\end{cases}$$

### Angular Distribution

**Positive Regions** ($\phi_{sign} = 0$):

- $\theta \in [0°, 30°) \cup [60°, 90°) \cup [120°, 150°) \cup [180°, 210°) \cup [240°, 270°) \cup [300°, 330°)$
- Six sectors total, each occupying the first 30° of a 60° interval

**Negative Regions** ($\phi_{sign} = \pi$):

- $\theta \in [30°, 60°) \cup [90°, 120°) \cup [150°, 180°) \cup [210°, 240°) \cup [270°, 300°) \cup [330°, 360°)$
- Six sectors total, each occupying the second 30° of a 60° interval

### Coordinate Transformation

In the Cartesian coordinates $(x', y')$ of the SLM plane:
$$\theta = \arctan2(y', x')$$
$$\phi_{sign}(x', y') = \pi \cdot \mathbb{1}_{\{\cos(3\theta) < 0\}}$$

where $\mathbb{1}$ is the indicator function (logical condition)

### Mathematical Expression

$$\phi_{pattern}(x', y') = \begin{cases}
0 & \text{if } \cos(3 \cdot \arctan2(y', x')) \geq 0 \\
\pi & \text{if } \cos(3 \cdot \arctan2(y', x')) < 0
\end{cases}$$

This results in a six-fold symmetric binary phase pattern, similar to a spiral phase plate but with six-fold rotational symmetry.

### Implementation Results

#### Phase Modulation Patterns

| Phase-Only Pattern | Combined with Grating |
|:-----------------:|:--------------------:|
| ![Phase modulation pattern](./data/phase_pattern_only.png) | ![Combined phase pattern](./data/phase_pattern_combined.png) |
| **Phase-Only Pattern** (phase_pattern_only.png) | **Phase Pattern with Grating** (phase_pattern_combined.png) |
| Binary phase (0 or π) \| Six-fold symmetry | Linear grating + phase modulation |
| ✓ Represents sign(cos(3θ)) | ✓ Achieves both displacement and sign modulation |

**Notes**:

- **Left Image**: Pure phase modulation pattern showing six sectors with 0/π phase distribution and a singularity at the center
- **Right Image**: Complete phase pattern combining 45° linear grating with six-fold phase modulation
- This implementation achieves sign modulation only; amplitude modulation is still needed for complete realization of $E \propto \cos(3\theta)$

---

## III. Amplitude Modulation

### Objective
Implement a spatial amplitude distribution of $A(\theta) = |\cos(3\theta)|$ to create a six-petal intensity pattern.

### Challenge
SLMs typically only modulate phase (8-bit phase depth) and cannot directly modulate amplitude.

### Solution: Checkerboard Encoding

#### Core Principle: Phase-Based Amplitude Simulation

**Problem**: How can we represent a complex amplitude $U = A \cdot e^{i\psi}$ using a phase-only SLM?

**Solution**: Through spatial modulation — divide a "logical pixel" into multiple sub-pixels (e.g., 2×2 blocks) and use their phase combinations to simulate amplitude.

#### Mathematical Foundation

Consider a 2×2 block where $N_1$ pixels are assigned phase $\psi$, $N_2$ pixels are assigned phase $\psi + \pi$, with total pixel count $N = N_1 + N_2 = 4$.

The spatially averaged complex amplitude is:
$$U_{\text{avg}} = \frac{1}{N} \left( N_1 e^{i\psi} + N_2 e^{i(\psi + \pi)} \right) = \frac{N_1 - N_2}{N} e^{i\psi}$$

The effective amplitude becomes:
$$A_{\text{eff}} = \left| \frac{N_1 - N_2}{N} \right|$$

**Examples** (2×2 block):
- $N_1 = 4, N_2 = 0$ → $A = 1.0$ (Full brightness)
- $N_1 = 3, N_2 = 1$ → $A = 0.5$ (Medium brightness)
- $N_1 = 2, N_2 = 2$ → $A = 0.0$ (Complete darkness)

✅ **Key Concept**: Trading spatial resolution for amplitude modulation capability

#### Encoding Relationship

For a target amplitude $A_{target}(x', y') \in [0, 1]$, the number of pixels in a 2×2 block that should be set to phase $\psi$ is:
$$N_1 = \text{round}\left( \frac{N \cdot (1 + A_{target})}{2} \right)$$

Alternatively, using duty cycle:
$$\text{ratio}_{\psi}(x', y') = \frac{1 + A_{target}(x', y')}{2}$$

This means: within the block at this position, a proportion of $\text{ratio}_{\psi}$ pixels are set to $\psi$, while the remainder are set to $\psi + \pi$.

#### Resolution Trade-off: Understanding the Cost

**Why Does Resolution Decrease?**

The essence of Checkerboard encoding is **spatial averaging**:
1. Multiple physical pixels (e.g., 2×2 = 4 pixels) are combined into one "logical pixel"
2. Within this block, different phase combinations of pixels create the average target amplitude
3. The detector (e.g., CCD) in the far field receives the spatial average effect of this block

**Impact Analysis**:

| Original Resolution | Block Size | Effective Resolution | Resolution Loss |
|-------------------|------------|---------------------|-----------------|
| 1920×1080 | 2×2 | 960×540 | 75% |
| 1920×1080 | 3×3 | 640×360 | 89% |
| 1920×1080 | 4×4 | 480×270 | 94% |

**Physical Interpretation**:

In Fourier optics, the spatial frequencies in the SLM plane determine the pattern detail on the CCD:
- **Original**: 1920×1080 independent phase points → can represent high-frequency details
- **After Checkerboard**: Only 960×540 independent amplitude points → high-frequency information is lost

### Target Amplitude Function
$$A_{target}(x', y') = |\cos(3\theta)|$$

where $\theta = \arctan2(y', x')$

### Implementation Details

#### Challenge: How to Implement Spatially Varying Amplitude $|\cos(3\theta)|$?

**Key Challenges**:
- The amplitude $|\cos(3\theta)|$ varies **continuously with position**
- Different positions $(x', y')$ have different angles $\theta = \arctan2(y', x')$
- Therefore, each position requires a unique amplitude value

**Solution Strategy**:
1. Calculate the angle $\theta_{ij}$ for each pixel $(i, j)$ on the SLM
2. Compute target amplitude $A_{target}(i,j) = |\cos(3\theta_{ij})|$
3. Divide the SLM into 2×2 pixel blocks
4. Generate Checkerboard mask for each block based on its average amplitude $A_{\text{block}}$
5. Use mask to determine which pixels within each block get a $\pi$ phase shift

#### Step 1: Generate Spatially Varying Target Amplitude

For each pixel $(i, j)$ on the SLM:

**Physical Coordinates** (relative to SLM center):
$$x'(i,j) = (i - 960) \times 8\mu\text{m}$$
$$y'(i,j) = (j - 540) \times 8\mu\text{m}$$

**Polar Angle**:
$$\theta(i,j) = \arctan2(y'(i,j), x'(i,j))$$

**Target Amplitude** (normalized to $[0, 1]$):
$$A_{target}(i,j) = |\cos(3\theta(i,j))|$$

This generates a **1920×1080 amplitude matrix** with unique values at each position.

**Key Feature**: $A_{target}$ exhibits a six-petal distribution in space:
- Peak values ($|\cos(3\theta)| = 1$) at $\theta = 0°, 60°, 120°, 180°, 240°, 300°$
- Zero values ($|\cos(3\theta)| = 0$) at $\theta = 30°, 90°, 150°, 210°, 270°, 330°$

#### Step 2: Divide SLM into 2×2 Blocks

The 1920×1080 pixel SLM is divided into:
- 960 blocks horizontally
- 540 blocks vertically
- Total: 960×540 = 518,400 logical units

For block $(\text{block}_i, \text{block}_j)$, the four constituent physical pixels are:
$$\begin{cases}
(2 \cdot \text{block}_i, \, 2 \cdot \text{block}_j) \\
(2 \cdot \text{block}_i + 1, \, 2 \cdot \text{block}_j) \\
(2 \cdot \text{block}_i, \, 2 \cdot \text{block}_j + 1) \\
(2 \cdot \text{block}_i + 1, \, 2 \cdot \text{block}_j + 1)
\end{cases}$$

#### Step 3: Calculate Block Average Amplitude

For block $(\text{block}_i, \text{block}_j)$:
$$A_{\text{block}} = \frac{1}{4} \sum_{m=0}^{1} \sum_{n=0}^{1} A_{target}(2 \cdot \text{block}_i + m, \, 2 \cdot \text{block}_j + n)$$

**Physical Significance**: Since each 2×2 block is small (16μm × 16μm), the amplitude variation within the block is minimal, justifying the use of an average value.

#### Step 4: Generate Checkerboard Mask Based on Amplitude

**Threshold Matrix Method** (recommended):

Define a fixed 2×2 threshold matrix:
$$T = \begin{bmatrix} 0.125 & 0.625 \\ 0.875 & 0.375 \end{bmatrix}$$

Calculate duty cycle:
$$\text{ratio} = \frac{1 + A_{\text{block}}}{2}$$

For each sub-pixel $(\text{sub}_i, \text{sub}_j) \in \{0, 1\} \times \{0, 1\}$ within the block:
$$\text{mask}(\text{sub}_i, \text{sub}_j) = \begin{cases}
0 & \text{if } T(\text{sub}_j, \text{sub}_i) < \text{ratio} \\
\pi & \text{otherwise}
\end{cases}$$

**Examples**:
- For $A_{\text{block}} = 1.0$ → $\text{ratio} = 1.0$ → all thresholds < 1.0 → all mask=0 (no phase flip)
- For $A_{\text{block}} = 0.0$ → $\text{ratio} = 0.5$ → half mask=0, half mask=π → complete cancellation
- For $A_{\text{block}} = 0.5$ → $\text{ratio} = 0.75$ → ~75% no flip → medium amplitude

#### Physical Visualization: Six-Petal Amplitude Distribution Encoding

<div style="text-align: center;">

**Amplitude Distribution Diagram** (viewed from SLM center):
```
        0°
        ↑  (A=1)
   330° | 30°
        |     (A=0)
300° ———+——— 60°
 (A=1)  |     (A=1)
   270° | 90°
        ↓  (A=0)
       180°
```

**After Checkerboard Encoding**:
- Near $\theta = 0°, 60°, 120°...$ (amplitude peaks): Almost all pixels in block maintain original phase
- Near $\theta = 30°, 90°, 150°...$ (amplitude valleys): Half pixels get π phase flip, resulting in zero amplitude
- In intermediate regions: Flip ratio dynamically adjusted according to $|\cos(3\theta)|$ value

</div>

<img src="./data/amplitude_mask.png" alt="amplitude_mask" style="zoom:33%;" />

---

## IV. Gaussian Aperture

### Objective
**Restrict the effective working area of the SLM** by zeroing out mask values in low-illumination peripheral regions to prevent ineffective pixels from participating in modulation.

### Background: Gaussian Nature of Incident Light

In practical optical systems, the beam incident on the SLM is a **Gaussian beam** with intensity distribution:
$$I_{\text{incident}}(r) = I_0 \exp\left(-\frac{2r^2}{w_0^2}\right)$$

where:
- $r = \sqrt{x'^2 + y'^2}$ is the radial distance from the SLM center
- $w_0$ is the beam waist radius, defined as the distance where intensity falls to $1/e^2$ of its central value
- For this project: $w_0 \approx 1$ mm (determined by experimental incident beam)

### Problem: Ineffective Modulation in Peripheral Regions

**Core Issue**: The incident light does not uniformly illuminate the entire SLM

Being a Gaussian beam, only the central region receives effective illumination, while peripheral regions receive negligible light:

For $w_0 = 1$ mm:
- At $r = 1$ mm: Intensity drops to $e^{-1} \approx 37\%$ of central value
- At $r = 2$ mm: Intensity falls to $e^{-4} \approx 1.8\%$ of central value
- At $r = 3$ mm: Intensity diminishes to $e^{-9} \approx 0.01\%$ of central value

**Conclusion**: SLM pixels in peripheral regions receive negligible incident light. Any phase/amplitude modulation in these regions is ineffective and may introduce noise.

### Solution: Apply Gaussian Aperture to Clear Peripheral Regions

#### Implementation: Threshold-Based Truncation

Direct masking of the existing pattern:

```matlab
% 1. Load the generated Checkerboard mask
data = load('amplitude_data.mat');
amplitude_mask_no_aperture = data.amplitude_mask;

% 2. Generate Gaussian aperture
gaussian_aperture = exp(-r.^2 / w0^2);

% 3. Apply threshold to clear low-intensity regions
aperture_threshold = 0.01;  % Retain regions with intensity > 1%
amplitude_mask_gaussian = amplitude_mask_no_aperture;
amplitude_mask_gaussian(gaussian_aperture < aperture_threshold) = 0;  % Clear periphery
```

<img src="./data/amplitude_mask_gaussian.png" alt="amplitude_mask_gaussian" style="zoom: 33%;" />

---

## V. Hologram Synthesis

### Objective
Combine the three modules — grating phase, phase modulation, and amplitude modulation — into the final SLM hologram.

### Mathematical Foundation

The final SLM phase distribution is the superposition of three components:

$$\Phi_{\text{final}}(x', y') = \left[\Phi_{\text{grating}}(x', y') + \Phi_{\text{phase}}(x', y') + \Phi_{\text{amplitude}}(x', y')\right] \bmod 2\pi$$

where:
- $\Phi_{\text{grating}} = k_x x' + k_y y'$: Linear phase grating, range $[0, 2\pi)$
- $\Phi_{\text{phase}} \in \{0, \pi\}$: Binary phase modulation representing $\text{sign}[\cos(3\theta)]$
- $\Phi_{\text{amplitude}} \in \{0, \pi\}$: Checkerboard mask encoding $|\cos(3\theta)|$

**Modulo Operation**: Since all phase components lie within $[0, 2\pi)$ or $\{0, \pi\}$, their sum may exceed $2\pi$. The modulo operation ensures the final phase remains within the $[0, 2\pi)$ range.

### Hologram Examples

**With Gaussian Aperture**:

<img src="./data/hologram_final_gaussian.png" alt="hologram_final_gaussian" style="zoom: 33%;" />

**Without Aperture** (for comparison):

<img src="./data/hologram_final_no_aperture.png" alt="hologram_final_no_aperture" style="zoom: 33%;" />

---

## VI. CCD Simulation

### Objective
Validate the hologram design by simulating intensity distribution on the CCD plane in a 4f system using Fourier optics principles.

### Physical Principles

#### Fourier Transform Relations in 4f System

In a standard 4f Fourier transform optical system, the CCD plane represents the **spatial Fourier transform** of the SLM plane:

$$E_{\text{CCD}}(x, y) = \mathcal{F}\left\{E_{\text{SLM}}(x', y') \cdot \exp[i\Phi_{\text{final}}(x', y')]\right\}$$

where:
- $E_{\text{SLM}}(x', y') = E_0 \exp\left(-\frac{r'^2}{w_0^2}\right)$: Incident Gaussian field
- $\exp[i\Phi_{\text{final}}(x', y')]$: SLM phase modulation
- $\mathcal{F}\{\cdot\}$: 2D Fourier transform operator

#### Coordinate Mapping

Relationship between frequency coordinates $(f_x, f_y)$ and CCD physical coordinates $(x, y)$:

$$x = \lambda f \cdot f_x, \quad y = \lambda f \cdot f_y$$

where $f$ is the lens focal length and $\lambda$ is the wavelength.

#### Intensity Calculation

The measured intensity on the CCD is the square of the electric field amplitude:

$$I_{\text{CCD}}(x, y) = |E_{\text{CCD}}(x, y)|^2$$

### Numerical Implementation

#### 1. Generate Incident Field

```matlab
% Gaussian beam
w0 = 1e-3;  % Beam waist 1 mm
E_incident = exp(-r_SLM.^2 / w0^2);
E_incident = E_incident / max(E_incident(:));  % Normalize
```

#### 2. Apply SLM Phase Modulation

```matlab
% Load hologram phase
Phi_final = hologram_data.Phi_final;

% Complex amplitude after SLM modulation
E_SLM = E_incident .* exp(1i * Phi_final);
```

#### 3. Fourier Transform to CCD Plane

```matlab
% 2D FFT (zero frequency at center)
E_CCD_raw = fftshift(fft2(ifftshift(E_SLM)));

% Map frequency coordinates to CCD physical coordinates
df_x = 1 / (SLM_width * pixel_size);
df_y = 1 / (SLM_height * pixel_size);
f_x = (freq_i - SLM_width/2) * df_x;
f_y = (freq_j - SLM_height/2) * df_y;
x_CCD = lambda * f * f_x;
y_CCD = lambda * f * f_y;
```

#### 4. Calculate Intensity Distribution

```matlab
% Intensity = amplitude squared
I_CCD = abs(E_CCD_raw).^2;
I_CCD = I_CCD / max(I_CCD(:));  % Normalize
```

### Visualization Output

The script generates **4 subplots** (2×2 layout):

#### Subplot 1: Full CCD Plane (Logarithmic Scale)
- Displays intensity distribution across entire CCD (logarithmic scale)
- Reveals distribution of all diffraction orders
- Green markers indicate target position $(2, -2)$ mm and ROI window

#### Subplot 2: Full CCD Plane (Linear Scale)
- Linear scale visualization emphasizing main spot
- Higher-order diffractions suppressed due to weak intensity
- Clear view of primary features

#### Subplot 3: Target Position ROI (Simulation Results)
- Extracts $\pm 1$ mm window around target position
- Shows simulated intensity distribution
- Expected to display six-petal pattern

#### Subplot 4: Target Position ROI (Theoretical Reference)
- Theoretical $I \propto \cos^2(3\phi)$ pattern
- Includes Gaussian envelope to simulate finite spot size
- For visual comparison (qualitative analysis)

### Implementation Code

Complete script: `SimulateCCD.m`

**Key Parameters**:
```matlab
use_gaussian_aperture = true;  % Select hologram version
roi_size = 1e-3;               % ROI half-width ±1 mm
spot_size = 0.5e-3;            % Theoretical spot characteristic size 0.5 mm
```

### Simulation Results

**With Gaussian Aperture**:

<img src="./data/CCD_simulation_gaussian.png" alt="CCD_simulation_gaussian" style="zoom: 50%;" />

**Without Aperture** (for comparison):

<img src="./data/CCD_simulation_no_aperture.png" alt="CCD_simulation_no_aperture" style="zoom: 50%;" />

### Key Observations

1. **Full CCD Plane (Logarithmic Scale)**:
   - Zero-order diffraction: Located at target position $(2, -2)$ mm, highest intensity
   - First-order diffraction: Weak spots distributed around zero order
   - Higher-order diffraction: Even weaker orders visible on logarithmic scale

2. **Full CCD Plane (Linear Scale)**:
   - Primary spot clearly visible
   - Higher-order diffraction suppressed (too weak)
   - Enables assessment of energy concentration at target position

3. **Target Position ROI (Simulation)**:
   - **Six-petal structure**: Clear visualization of $\cos^2(3\phi)$ pattern
   - Petal orientation: Intensity peaks at 60° intervals
   - Central intensity: Should approach maximum value

4. **Theoretical Reference**:
   - Ideal six-petal pattern (no diffraction, no noise)
   - Provides visual benchmark for validating simulation results

5. **Aperture Comparison**:
   - **With aperture**: Better energy concentration, more regular spot pattern, lower noise
   - **Without aperture**: Higher peripheral noise, potential non-ideal effects

### Output Files

- **CCD_simulation_gaussian.png**: Simulation results with Gaussian aperture
- **CCD_simulation_no_aperture.png**: Simulation results without aperture

---