# SLM 全息图项目工作笔记

## 项目目标

<img src="./assets/Model_target.jpg" alt="Model_target" style="zoom:80%;" />

生成合适的SLM全息图，在CCD上生成光强 $I \propto \cos^2(3\phi)$ 的图像（电场 $E \propto \cos(3\phi)$）

## 光学系统参数

### 光源
- 类型：高斯平行光
- 束腰：$w \approx 1$ mm

### SLM参数
- 分辨率：1920 × 1080 像素
- 像素尺寸：8 μm
- 灰度深度：8-bit (0-255)
- 有效面积：15.36 mm × 8.64 mm

### 4f系统
- 透镜焦距：$f = 300$ mm
- SLM位置：透镜前焦点
- CCD位置：透镜后焦点
- 配置：标准傅里叶变换光学系统

### 目标位置
- CCD上目标光斑位置：$(x, y) = (2, -2)$ mm

---

## 项目目标明确

### 最终效果
在CCD上 $(2, -2)$ mm 位置生成**六瓣花瓣图案**：
- **光强分布**：$I(\theta) \propto \cos^2(3\theta)$
- **电场表示**：$E(\theta) \propto \cos(3\theta) = |\cos(3\theta)| \cdot e^{i\phi(\theta)}$
  - 振幅：$A(\theta) = |\cos(3\theta)|$
  - 相位：$\phi(\theta) = \begin{cases} 0 & \text{if } \cos(3\theta) \geq 0 \\ \pi & \text{if } \cos(3\theta) < 0 \end{cases}$
- **角度定义**：$\theta$ 为从光斑中心向外的极角，$\theta=0$ 对应 +x 轴方向

### 实现策略
使用纯相位SLM，通过以下三个模块实现：
1. **光栅设计**：线性相位光栅，将图案平移到目标位置
2. **相位调制**：二值相位，表示电场的正负（$0$ 或 $\pi$）
3. **振幅调制**：Checkerboard编码，实现 $|\cos(3\theta)|$ 的振幅分布

---

## 一、光栅设计（Grating Phase）

### 目的
将光斑从SLM中心衍射到CCD上的目标位置 $(x_{target}, y_{target}) = (2, -2)$ mm

### 原理

<img src="./assets/kx_cal.jpg" alt="kx_cal" style="zoom:80%;" />

在4f系统中，SLM上的线性相位光栅会使光束在后焦面（CCD）上产生横向位移：
$$\phi_{grating}(x', y') = k_x x' + k_y y'$$

位移关系：
$$k_x = k \frac{x_0}{f}, \quad k_y = k \frac{y_0}{f}$$

其中 $k = \frac{2\pi}{\lambda}$ 是波数，$(x_0, y_0)$ 是目标位置坐标。

### 参数计算
**已知参数**：
- 波长：$\lambda = 633$ nm，波数：$k = \frac{2\pi}{\lambda} = 9929.9$ rad/mm
- 焦距：$f = 300$ mm
- 目标位置：$(x_0, y_0) = (2, -2)$ mm

**所需波矢分量**：
$$k_x = k \frac{x_0}{f} = 9929.9 \times \frac{2}{300} = 66.16 \text{ rad/mm}$$

$$k_y = k \frac{y_0}{f} = 9929.9 \times \frac{-2}{300} = -66.16 \text{ rad/mm}$$

**光栅周期**（在SLM平面）：

x方向周期：
$$T_x = \frac{2\pi}{|k_x|} = \frac{2\pi}{66.16} = 95.0 \text{ μm} = 11.88 \text{ 像素}$$

y方向周期：
$$T_y = \frac{2\pi}{|k_y|} = \frac{2\pi}{66.16} = 95.0 \text{ μm} = 11.88 \text{ 像素}$$

**像素化优化**：

由于SLM像素数量必须为整数，我们采用最接近的整数周期：
$$T_x^{pixel} = T_y^{pixel} = 12 \text{ 像素}$$

这将导致实际波矢分量的微调：
$$k_x^{actual} = \frac{2\pi}{12 \times 8\mu m} = \frac{2\pi}{96\mu m} = 65.45 \text{ rad/mm}$$
$$k_y^{actual} = -65.45 \text{ rad/mm}$$

对应的实际光斑位置：
$$x_{actual} = \frac{\lambda f}{2\pi} k_x^{actual} = \frac{k_x^{actual}}{k} \cdot f = \frac{65.45}{9929.9} \times 300 = 1.979 \text{ mm}$$
$$y_{actual} = -1.979 \text{ mm}$$

**偏差分析**：
- 目标位置：$(2.000, -2.000)$ mm
- 实际位置：$(1.979, -1.979)$ mm
- 位置误差：$\Delta r = 0.021$ mm = 21 μm（约 0.5 个SLM像素的投影）
- 相对误差：$\frac{\Delta r}{r_0} = \frac{0.021}{\sqrt{2} \times 2} \times 100\% = 0.74\%$

**结论**：像素化带来的误差很小（< 1%），可以接受。

光栅方向：沿 $(1, -1)$ 方向（45°向右下），条纹沿 $(1, 1)$ 方向

### 数学表达
$$\phi_{grating}(x', y') = 66.16 \cdot x' - 66.16 \cdot y' \quad \text{(单位：mm)}$$

或以像素坐标 $(i, j)$ 表示（像素尺寸 8 μm）：
$$\phi_{grating}(i, j) = k_x \cdot 8\mu m \cdot i + k_y \cdot 8\mu m \cdot j = \frac{2\pi}{8.40}(i - j)$$

### 实际生成结果

#### 理论版本 vs 像素化版本

<div style="display: flex; justify-content: space-around;">
<div style="text-align: center;">
<img src="./data/grating_theory.png" alt="理论版本" width="400"/>
<p><b>理论版本</b> (grating_theory.png)<br/>周期: 11.88 像素 | 位置: (2.000, -2.000) mm<br/>✓ 光滑无毛刺 | ⚠️ 非整数周期</p>
</div>
<div style="text-align: center;">
<img src="./data/grating_actual.png" alt="像素化版本" width="400"/>
<p><b>像素化版本</b> (grating_actual.png)<br/>周期: 12 像素 | 位置: (1.979, -1.979) mm<br/>⚠️ 可能有轻微毛刺 | ✓ 整数周期（实际可用）</p>
</div>
</div>

---

## 二、相位调制（Phase Pattern）

### 目的
实现电场的正负符号调制，使得 $E(\theta) = \cos(3\theta)$

### 原理
电场 $\cos(3\theta)$ 可以分解为：
$$\cos(3\theta) = |\cos(3\theta)| \cdot \text{sign}(\cos(3\theta))$$

其中符号函数通过相位表示：
$$\text{sign}(\cos(3\theta)) = e^{i\phi_{sign}(\theta)}$$
$$\phi_{sign}(\theta) = \begin{cases}
0 & \text{if } \cos(3\theta) \geq 0 \\
\pi & \text{if } \cos(3\theta) < 0
\end{cases}$$

### 角度分布
**正值区域**（$\phi_{sign} = 0$）：
- $\theta \in [0°, 30°) \cup [60°, 90°) \cup [120°, 150°) \cup [180°, 210°) \cup [240°, 270°) \cup [300°, 330°)$
- 共6个区域，每个60°间隔中的前30°

**负值区域**（$\phi_{sign} = \pi$）：
- $\theta \in [30°, 60°) \cup [90°, 120°) \cup [150°, 180°) \cup [210°, 240°) \cup [270°, 300°) \cup [330°, 360°)$
- 共6个区域，每个60°间隔中的后30°

### 坐标转换
在SLM平面的笛卡尔坐标 $(x', y')$ 中：
$$\theta = \arctan2(y', x')$$
$$\phi_{sign}(x', y') = \pi \cdot \mathbb{1}_{\{\cos(3\theta) < 0\}}$$

其中 $\mathbb{1}$ 是指示函数（判断条件）

### 数学表达
$$\phi_{pattern}(x', y') = \begin{cases}
0 & \text{if } \cos(3 \cdot \arctan2(y', x')) \geq 0 \\
\pi & \text{if } \cos(3 \cdot \arctan2(y', x')) < 0
\end{cases}$$

这是一个六瓣的二值相位图案，类似于螺旋相位板但具有六重对称性。

### 实际生成结果

#### 相位调制图案

<div style="display: flex; justify-content: space-around;">
<div style="text-align: center;">
<img src="./data/phase_pattern_only.png" alt="相位调制图案" width="400"/>
<p><b>相位调制图案</b> (phase_pattern_only.png)<br/>二值相位 (0 或 π) | 六重对称性<br/>✓ 表示 sign(cos(3θ)) 的正负</p>
</div>
<div style="text-align: center;">
<img src="./data/phase_pattern_combined.png" alt="光栅+相位调制" width="400"/>
<p><b>光栅 + 相位调制</b> (phase_pattern_combined.png)<br/>叠加线性光栅和相位调制<br/>✓ 同时实现位移和符号调制</p>
</div>
</div>

**说明**：
- **左图**：纯相位调制图案，清晰展示六个扇区的0/π相位分布，中心为奇点
- **右图**：叠加光栅后的完整相位图，包含45°方向的光栅条纹和六瓣相位调制
- 此时仅实现电场符号调制，还需振幅调制才能完整实现 $E \propto \cos(3\theta)$



---

## 三、振幅调制（Amplitude Modulation）

### 目的
实现空间振幅分布 $A(\theta) = |\cos(3\theta)|$，形成六瓣强度图案

### 挑战
SLM通常只能调制相位（8-bit相位深度），无法直接调制振幅

### 解决方案：Checkerboard编码

#### 核心原理：用相位模拟振幅

**问题**：如何用纯相位SLM表示复振幅 $U = A \cdot e^{i\psi}$？

**答案**：通过空间调制 —— 把一个"逻辑像素"分成多个子像素（如2×2块），用子像素的相位组合来模拟振幅。

#### 数学原理

设一个2×2块中，$N_1$ 个像素写相位 $\psi$，$N_2$ 个写相位 $\psi + \pi$，总像素数 $N = N_1 + N_2 = 4$。

空间平均后的复振幅为：
$$U_{\text{avg}} = \frac{1}{N} \left( N_1 e^{i\psi} + N_2 e^{i(\psi + \pi)} \right) = \frac{N_1 - N_2}{N} e^{i\psi}$$

等效振幅为：
$$A_{\text{eff}} = \left| \frac{N_1 - N_2}{N} \right|$$

**举例**（2×2块）：
- $N_1 = 4, N_2 = 0$ → $A = 1.0$ （全亮）
- $N_1 = 3, N_2 = 1$ → $A = 0.5$ （中等）
- $N_1 = 2, N_2 = 2$ → $A = 0.0$ （全暗）

✅ **本质**：牺牲空间分辨率换取振幅调制能力

#### 编码关系

对于目标振幅 $A_{target}(x', y') \in [0, 1]$，在2×2块中需要写 $\psi$ 的像素数为：
$$N_1 = \text{round}\left( \frac{N \cdot (1 + A_{target})}{2} \right)$$

或使用占空比：
$$\text{ratio}_{\psi}(x', y') = \frac{1 + A_{target}(x', y')}{2}$$

即：该位置块内，$\text{ratio}_{\psi}$ 比例的像素设为 $\psi$，其余设为 $\psi + \pi$。

#### 分辨率弊端及其根源

**为什么会降低分辨率？**

Checkerboard编码的本质是**空间平均**：
1. 把多个物理像素（如2×2 = 4个）组合成一个"逻辑像素"
2. 在这个块内，用不同相位的像素组合来"平均"出目标振幅
3. 探测器（如CCD）在远场接收时，看到的是这个块的空间平均效果

**具体影响**：

| 原始分辨率 | 块大小 | 有效分辨率 | 分辨率损失 |
|----------|-------|-----------|-----------|
| 1920×1080 | 2×2 | 960×540 | 75% |
| 1920×1080 | 3×3 | 640×360 | 89% |
| 1920×1080 | 4×4 | 480×270 | 94% |

**物理解释**：

在傅里叶光学中，SLM平面的空间频率决定了CCD上图案的精细程度：
- **原本**：1920×1080个独立相位点 → 可表示高频细节
- **Checkerboard后**：实际只有960×540个独立振幅点 → 高频信息丢失

### 目标振幅函数
$$A_{target}(x', y') = |\cos(3\theta)|$$

其中 $\theta = \arctan2(y', x')$

### 具体编码实现

#### 问题：如何实现空间变化的振幅 $|\cos(3\theta)|$？

**挑战**：
- 振幅 $|\cos(3\theta)|$ 是**随位置连续变化**的
- 不同位置的 $(x', y')$ 有不同的 $\theta = \arctan2(y', x')$
- 因此每个位置需要不同的振幅值

**解决思路**：
1. 对于SLM上每个像素 $(i, j)$，计算其对应的角度 $\theta_{ij}$
2. 计算目标振幅 $A_{target}(i,j) = |\cos(3\theta_{ij})|$
3. 将SLM划分为2×2像素块
4. 对每个块，根据其平均振幅 $A_{\text{block}}$ 生成Checkerboard掩膜
5. 掩膜决定该块内哪些像素相位翻转 $\pi$

#### Step 1: 生成空间变化的目标振幅

对于SLM上的每个像素 $(i, j)$：

**物理坐标**（相对SLM中心）：
$$x'(i,j) = (i - 960) \times 8\mu\text{m}$$
$$y'(i,j) = (j - 540) \times 8\mu\text{m}$$

**极角**：
$$\theta(i,j) = \arctan2(y'(i,j), x'(i,j))$$

**目标振幅**（归一化到 $[0, 1]$）：
$$A_{target}(i,j) = |\cos(3\theta(i,j))|$$

这样就得到了一个 **1920×1080 的振幅矩阵**，每个位置的值不同。

**关键**：$A_{target}$ 在空间上呈现六瓣分布：
- 当 $\theta = 0°, 60°, 120°, 180°, 240°, 300°$ 时，$|\cos(3\theta)| = 1$（峰值）
- 当 $\theta = 30°, 90°, 150°, 210°, 270°, 330°$ 时，$|\cos(3\theta)| = 0$（谷值）

#### Step 2: 将SLM划分为2×2块

SLM的 1920×1080 像素被划分为：
- 水平方向：960 个块
- 垂直方向：540 个块
- 总共：960×540 = 518,400 个逻辑单元

对于块 $(\text{block}_i, \text{block}_j)$，其包含的4个物理像素为：
$$\begin{cases}
(2 \cdot \text{block}_i, \, 2 \cdot \text{block}_j) \\
(2 \cdot \text{block}_i + 1, \, 2 \cdot \text{block}_j) \\
(2 \cdot \text{block}_i, \, 2 \cdot \text{block}_j + 1) \\
(2 \cdot \text{block}_i + 1, \, 2 \cdot \text{block}_j + 1)
\end{cases}$$

#### Step 3: 计算每个块的平均振幅

对于块 $(\text{block}_i, \text{block}_j)$：
$$A_{\text{block}} = \frac{1}{4} \sum_{m=0}^{1} \sum_{n=0}^{1} A_{target}(2 \cdot \text{block}_i + m, \, 2 \cdot \text{block}_j + n)$$

**物理意义**：因为2×2块很小（16μm × 16μm），块内的振幅变化很小，可以用平均值代表。

#### Step 4: 根据振幅生成Checkerboard掩膜

**阈值矩阵法**（推荐）：

定义固定的2×2阈值矩阵：
$$T = \begin{bmatrix} 0.125 & 0.625 \\ 0.875 & 0.375 \end{bmatrix}$$

计算占空比：
$$\text{ratio} = \frac{1 + A_{\text{block}}}{2}$$

对于块内每个子像素 $(\text{sub}_i, \text{sub}_j) \in \{0, 1\} \times \{0, 1\}$：
$$\text{mask}(\text{sub}_i, \text{sub}_j) = \begin{cases}
0 & \text{if } T(\text{sub}_j, \text{sub}_i) < \text{ratio} \\
\pi & \text{otherwise}
\end{cases}$$

**举例**：
- 如果 $A_{\text{block}} = 1.0$ → $\text{ratio} = 1.0$ → 所有阈值都 < 1.0 → 全部 mask=0（不翻转）
- 如果 $A_{\text{block}} = 0.0$ → $\text{ratio} = 0.5$ → 一半mask=0，一半mask=π → 相消为0
- 如果 $A_{\text{block}} = 0.5$ → $\text{ratio} = 0.75$ → 约75%不翻转 → 中等振幅

#### 物理图像：六瓣振幅分布如何编码

<div style="text-align: center;">

**振幅分布示意**（从SLM中心看）：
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

**Checkerboard编码后**：
- 在 $\theta = 0°, 60°, 120°...$ 附近（振幅峰值）：块内几乎所有像素保持原相位
- 在 $\theta = 30°, 90°, 150°...$ 附近（振幅谷值）：块内一半像素翻转 $\pi$，相消为0
- 在中间区域：根据 $|\cos(3\theta)|$ 的值，动态调整翻转比例

</div>

<img src="./data/amplitude_mask.png" alt="amplitude_mask" style="zoom:33%;" />

---

## 四、高斯光阑（Gaussian Aperture）

### 目的
**限制SLM的有效工作区域**，将边缘低光照区域的掩膜清零，避免无效像素参与调制

### 背景：入射光的高斯特性

在实际光学系统中，入射到SLM的光束是**高斯光束**，其强度分布为：
$$I_{\text{incident}}(r) = I_0 \exp\left(-\frac{2r^2}{w_0^2}\right)$$

其中：
- $r = \sqrt{x'^2 + y'^2}$ 是到SLM中心的径向距离
- $w_0$ 是光束束腰（半径），定义为强度降至中心的 $1/e^2$ 处
- 对于本项目：$w_0 \approx 1$ mm（由实验入射光决定）

### 问题：边缘区域的无效调制

**核心问题**：入射光并不是均匀照亮整个SLM

入射光是高斯光束，只有中心区域被有效照亮，边缘区域几乎没有光：

对于 $w_0 = 1$ mm：
- 在 $r = 1$ mm 处，强度降至中心的 $e^{-1} \approx 37\%$
- 在 $r = 2$ mm 处，强度仅为中心的 $e^{-4} \approx 1.8\%$
- 在 $r = 3$ mm 处，强度仅为 $e^{-9} \approx 0.01\%$

**结论**：边缘的SLM像素几乎没有入射光，无论显示什么相位/振幅都不起作用，反而可能引入噪声。

### 解决方案：应用高斯光阑清零边缘

#### 实现方法：阈值裁剪

直接在已有掩膜上裁剪：

```matlab
% 1. 加载已生成的 Checkerboard 掩膜
data = load('amplitude_data.mat');
amplitude_mask_no_aperture = data.amplitude_mask;

% 2. 生成高斯光阑
gaussian_aperture = exp(-r.^2 / w0^2);

% 3. 定义阈值，将低强度区域清零
aperture_threshold = 0.01;  % 保留强度 > 1% 的区域
amplitude_mask_gaussian = amplitude_mask_no_aperture;
amplitude_mask_gaussian(gaussian_aperture < aperture_threshold) = 0;  % 边缘清零
```

<img src="./data/amplitude_mask_gaussian.png" alt="amplitude_mask_gaussian" style="zoom: 33%;" />

---

## 五、全息图合成（Hologram Synthesis）

### 目的
将光栅相位、相位调制、振幅调制三个模块合成为最终的SLM全息图

### 数学原理

最终的 SLM 相位分布为三个模块的叠加：

$$\Phi_{\text{final}}(x', y') = \left[\Phi_{\text{grating}}(x', y') + \Phi_{\text{phase}}(x', y') + \Phi_{\text{amplitude}}(x', y')\right] \bmod 2\pi$$

其中：
- $\Phi_{\text{grating}} = k_x x' + k_y y'$：线性相位光栅，范围 $[0, 2\pi)$
- $\Phi_{\text{phase}} \in \{0, \pi\}$：二值相位调制，表示 $\text{sign}[\cos(3\theta)]$
- $\Phi_{\text{amplitude}} \in \{0, \pi\}$：Checkerboard 掩膜，编码 $|\cos(3\theta)|$

**模运算**：由于所有相位都在 $[0, 2\pi)$ 或 $\{0, \pi\}$ 范围内，叠加后可能超出 $2\pi$，因此需要取模运算以保持相位在 $[0, 2\pi)$ 范围。

### 全息图示例

**带高斯光阑版本**：

<img src="./data/hologram_final_gaussian.png" alt="hologram_final_gaussian" style="zoom: 33%;" />

**无光阑版本**（对比）：

<img src="./data/hologram_final_no_aperture.png" alt="hologram_final_no_aperture" style="zoom: 33%;" />

---

## 六、CCD 成像模拟（CCD Simulation）

### 目的
通过傅里叶光学模拟 4f 系统中 CCD 平面的光强分布，验证全息图设计的正确性

### 物理原理

#### 4f 系统的傅里叶变换关系

在标准 4f 傅里叶变换光学系统中，CCD 平面是 SLM 平面的**空域傅里叶变换**：

$$E_{\text{CCD}}(x, y) = \mathcal{F}\left\{E_{\text{SLM}}(x', y') \cdot \exp[i\Phi_{\text{final}}(x', y')]\right\}$$

其中：
- $E_{\text{SLM}}(x', y') = E_0 \exp\left(-\frac{r'^2}{w_0^2}\right)$：入射高斯光场
- $\exp[i\Phi_{\text{final}}(x', y')]$：SLM 相位调制
- $\mathcal{F}\{\cdot\}$：二维傅里叶变换算子

#### 坐标映射

频域坐标 $(f_x, f_y)$ 与 CCD 物理坐标 $(x, y)$ 的关系：

$$x = \lambda f \cdot f_x, \quad y = \lambda f \cdot f_y$$

其中 $f$ 为透镜焦距，$\lambda$ 为波长。

#### 光强计算

CCD 上测得的光强为电场振幅的平方：

$$I_{\text{CCD}}(x, y) = |E_{\text{CCD}}(x, y)|^2$$

### 数值实现

#### 1. 生成入射光场

```matlab
% 高斯光束
w0 = 1e-3;  % 束腰 1 mm
E_incident = exp(-r_SLM.^2 / w0^2);
E_incident = E_incident / max(E_incident(:));  % 归一化
```

#### 2. 应用 SLM 相位调制

```matlab
% 加载全息图相位
Phi_final = hologram_data.Phi_final;

% SLM 调制后的复振幅
E_SLM = E_incident .* exp(1i * Phi_final);
```

#### 3. 傅里叶变换到 CCD 平面

```matlab
% 2D FFT（零频移到中心）
E_CCD_raw = fftshift(fft2(ifftshift(E_SLM)));

% 频域坐标映射到 CCD 物理坐标
df_x = 1 / (SLM_width * pixel_size);
df_y = 1 / (SLM_height * pixel_size);
f_x = (freq_i - SLM_width/2) * df_x;
f_y = (freq_j - SLM_height/2) * df_y;
x_CCD = lambda * f * f_x;
y_CCD = lambda * f * f_y;
```

#### 4. 计算光强分布

```matlab
% 光强 = 振幅平方
I_CCD = abs(E_CCD_raw).^2;
I_CCD = I_CCD / max(I_CCD(:));  % 归一化
```

### 可视化输出

脚本生成 **4 个子图**（2×2 布局）：

#### 子图1：完整 CCD 平面（对数刻度）
- 显示整个 CCD 的光强分布（对数刻度）
- 可以观察到所有衍射级次的分布
- 绿色标记标注目标位置 $(2, -2)$ mm 和 ROI 窗口

#### 子图2：完整 CCD 平面（线性刻度）
- 线性刻度显示，突出主光斑
- 弱的高级衍射被抑制，便于观察主要特征

#### 子图3：目标位置 ROI（模拟结果）
- 提取目标位置 $\pm 1$ mm 的窗口
- 显示模拟得到的光强分布
- 应该呈现六瓣花瓣图案

#### 子图4：目标位置 ROI（理论参考）
- 理论的 $I \propto \cos^2(3\phi)$ 图案
- 添加高斯包络模拟光斑有限尺寸
- 用于视觉对比（不做定量分析）

### 实现代码

完整脚本：`SimulateCCD.m`

**关键参数**：
```matlab
use_gaussian_aperture = true;  % 选择全息图版本
roi_size = 1e-3;               % ROI 半宽度 ±1 mm
spot_size = 0.5e-3;            % 理论光斑特征尺寸 0.5 mm
```

### 模拟结果示例

**带高斯光阑版本**：

<img src="./data/CCD_simulation_gaussian.png" alt="CCD_simulation_gaussian" style="zoom: 50%;" />

**无光阑版本**（对比）：

<img src="./data/CCD_simulation_no_aperture.png" alt="CCD_simulation_no_aperture" style="zoom: 50%;" />

### 观察要点

1. **完整 CCD 平面（对数刻度）**：
   - 零级衍射：位于目标位置 $(2, -2)$ mm，最亮
   - 一级衍射：围绕零级分布的弱光斑
   - 高级衍射：更弱的衍射级次，在对数刻度下可见

2. **完整 CCD 平面（线性刻度）**：
   - 主光斑清晰可见
   - 高级衍射被抑制（强度太弱）
   - 可以判断能量是否集中在目标位置

3. **目标位置 ROI（模拟）**：
   - **六瓣花瓣结构**：应清晰可见 $\cos^2(3\phi)$ 的图案
   - 瓣片方向：每隔 60° 出现一个强度峰值
   - 中心强度：应接近最大值

4. **理论参考图**：
   - 理想的六瓣图案（无衍射、无噪声）
   - 用于视觉对比，验证模拟结果的正确性

5. **有/无光阑的差异**：
   - **带光阑**：能量更集中，光斑更规则，噪声更低
   - **无光阑**：边缘噪声较多，可能出现非理想效应

### 输出文件

- **CCD_simulation_gaussian.png**：带高斯光阑版本的模拟结果
- **CCD_simulation_no_aperture.png**：无光阑版本的模拟结果

---