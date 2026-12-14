# Benchmark 2 · CraigInv

主表和消融各运行一次。两次均为 r=0，18 题的 89 项主检查全部通过。下表以秒为单位，括号内包含最终验证。每次有 4 个初值直接通过，另 14 题迭代一轮。

| 程序 ID | Iter | 主表 | 消融 | 初值通过 |
|---|---:|---:|---:|---|
| z3sqrt | 0 | 0.02 (0.02) | 0.02 (0.02) | 是 |
| cohendiv | 1 | 0.36 (0.36) | 0.36 (0.37) | 否 |
| berkeley | 1 | 1.76 (1.81) | 1.75 (1.80) | 否 |
| euclidex2 | 1 | 0.16 (0.17) | 0.15 (0.16) | 否 |
| cohencu | 1 | 0.61 (0.61) | 0.60 (0.60) | 否 |
| fermat2 | 1 | 0.17 (0.17) | 0.16 (0.16) | 否 |
| firefly | 1 | 0.20 (0.20) | 0.19 (0.19) | 否 |
| mannadiv | 1 | 0.10 (0.10) | 0.11 (0.11) | 否 |
| freire1 | 0 | 0.02 (0.03) | 0.02 (0.03) | 是 |
| freire2 | 0 | 0.05 (0.05) | 0.05 (0.06) | 是 |
| illinois | 1 | 0.23 (0.24) | 0.26 (0.27) | 否 |
| lcm | 0 | 0.02 (0.03) | 0.02 (0.03) | 是 |
| wensley | 1 | 0.13 (0.67) | 0.12 (0.61) | 否 |
| mesi | 1 | 0.11 (0.11) | 0.11 (0.11) | 否 |
| moesi | 1 | 0.13 (0.14) | 0.13 (0.14) | 否 |
| petter | 1 | 0.10 (0.10) | 0.10 (0.10) | 否 |
| readerswriters | 1 | 0.14 (0.15) | 0.13 (0.14) | 否 |
| sqrt | 1 | 0.11 (0.12) | 0.11 (0.11) | 否 |

## 最终不变式

### z3sqrt

```text
va = vq^2 + 2*vp*vr
-ve <= 0
```

### cohendiv

```text
vx = vr + vq*vy
```

### berkeley

```text
vt = ve + vi + vn + vu
-vi <= 0
-ve <= 0
-vn <= 0
-vu <= 0
```

### euclidex2

```text
va = vp*vx + vr*vy
vb = vq*vx + vs*vy
```

### cohencu

```text
x = n^3
y = 1 + 3*n + 3*n^2
z = 6 + 6*n
```

### fermat2

```text
n = -r - u/2 + u^2/4 + v/2 - v^2/4
```

### firefly

```text
vt = vd + ve + vi + vs
-vd <= 0
-vs <= 0
-ve <= 0
-vi <= 0
```

### mannadiv

```text
x1 = x2*y1 + y2 + y3
```

### freire1

```text
a = -r + r^2 + 2*x
-x <= 0
```

### freire2

```text
s = 1/4 + 3*r^2
a = -1/4 + (3*r)/4 - (3*r^2)/2 + r^3 + x
-x <= 0
```

### illinois

```text
vt = vd + ve + vi + vs
-vd <= 0
-vs <= 0
-ve <= 0
-vi <= 0
```

### lcm

```text
c = u*x + v*y
```

### wensley

```text
va = vq*vy
vb = (vd*vq)/2
-vp <= 0
-vq <= 0
-ve <= 0
-vd <= 0
vy*vq-vp <= 0
vp-(vy+vd)*vq <= 0
```

### mesi

```text
vt = ve + vi + vm + vs
-vm <= 0
-vs <= 0
-ve <= 0
-vi <= 0
```

### moesi

```text
vt = ve + vi + vm + vo + vs
-vm <= 0
-vs <= 0
-ve <= 0
-vi <= 0
-vo <= 0
```

### petter

```text
s = -1/12*n^2 + (5*n^4)/12 - n^5/2 + n^6/6
```

### readerswriters

```text
k0 = k + c1*r + c2*w
r*w <= 0
-r*w <= 0
```

### sqrt

```text
su = 1 + 2*a + a^2
t = 1 + 2*a
a^2-n <= 0
```
