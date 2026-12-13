# make_pwl.py
BIT_RATE_MBPS = 100.0   # Change this to sweep (e.g., 50, 80, 100, 120, 150)
VDD = 1.8
T_BIT = 1e-6 / BIT_RATE_MBPS
T_EDGE = 0.05 * T_BIT   # 5% rise/fall time

with open("bitstream_bits.txt") as f:
    bits = [int(line.strip()) for line in f if line.strip()]

with open("pwl_stream.txt", "w") as out:
    t = 0.0
    prev_v = bits[0] * VDD
    out.write(f"0 {prev_v}\n")
    for b in bits[1:]:
        v = b * VDD
        t += T_BIT
        if v != prev_v:
            out.write(f"{t:.6e} {prev_v}\n")
            out.write(f"{t + T_EDGE:.6e} {v}\n")
            prev_v = v

print(f"Generated pwl_stream.txt for {BIT_RATE_MBPS} Mbps ({len(bits)} bits, total time = {t*1e9:.1f} ns)")