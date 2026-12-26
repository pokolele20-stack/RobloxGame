// Для divenum.py: расстояние частей тела друга до настоящей сетки хранителя по кадрам и лапы хранителя на дороге.
// g++ -O3 -march=native -fopenmp gap.cpp -o gap; gap вход выход
#include <cstdio>
#include <cmath>
#include <vector>
#include <algorithm>
using namespace std;
struct V { float x, y, z; };
static V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator*(V a, float k) { return {a.x * k, a.y * k, a.z * k}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static V near(V p, V a, V b, V c) {
	V ab = b - a, ac = c - a, ap = p - a; float d1 = dot(ab, ap), d2 = dot(ac, ap); if (d1 <= 0 && d2 <= 0) return a;
	V bp = p - b; float d3 = dot(ab, bp), d4 = dot(ac, bp); if (d3 >= 0 && d4 <= d3) return b;
	float vc = d1 * d4 - d3 * d2; if (vc <= 0 && d1 >= 0 && d3 <= 0) return a + ab * (d1 / (d1 - d3));
	V cp = p - c; float d5 = dot(ab, cp), d6 = dot(ac, cp); if (d6 >= 0 && d5 <= d6) return c;
	float vb = d5 * d2 - d1 * d6; if (vb <= 0 && d2 >= 0 && d6 <= 0) return a + ac * (d2 / (d2 - d6));
	float va = d3 * d6 - d5 * d4; if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) return b + (c - b) * ((d4 - d3) / (d4 - d3 + d5 - d6));
	float q = 1 / (va + vb + vc); return a + ab * (vb * q) + ac * (vc * q);
}
int main(int, char** a) {
	FILE* f = fopen(a[1], "rb"); int h[5]; if (fread(h, 4, 5, f) != 5) return 1;
	int N = h[0], B = h[1], F = h[2], P = h[3], L = h[4]; // вершин, костей, кадров, частей друга, лап
	vector<V> rest(N); vector<int> bi(N * 4); vector<float> bw(N * 4), M((size_t)F * B * 12), Q((size_t)F * P * 15), road((size_t)F * L); vector<int> leg(L);
	size_t ok = fread(rest.data(), 12, N, f) + fread(bi.data(), 4, N * 4, f) + fread(bw.data(), 4, N * 4, f) + fread(M.data(), 4, M.size(), f) + fread(Q.data(), 4, Q.size(), f) + fread(road.data(), 4, road.size(), f) + fread(leg.data(), 4, L, f); fclose(f); (void)ok;
	int C = 6; vector<float> out((size_t)F * P * C); vector<float> feet((size_t)F * L * 2);
	vector<vector<V>> prev(1);
	auto skin = [&](int t, vector<V>& v) { v.resize(N); float* m = &M[(size_t)t * B * 12];
		for (int i = 0; i < N; i++) { V r{0, 0, 0}; for (int k = 0; k < 4; k++) { float w = bw[i * 4 + k]; if (w <= 0) continue; float* q = m + bi[i * 4 + k] * 12; V p = rest[i];
			r = r + V{q[3] * p.x + q[4] * p.y + q[5] * p.z + q[0], q[6] * p.x + q[7] * p.y + q[8] * p.z + q[1], q[9] * p.x + q[10] * p.y + q[11] * p.z + q[2]} * w; } v[i] = r; } };
	#pragma omp parallel for schedule(dynamic, 8)
	for (int t = 0; t < F; t++) {
		vector<V> v, w; skin(t, v); if (t) skin(t - 1, w);
		for (int l = 0; l < L; l++) { float low = 1e9, slip = 0; int n = 0;
			for (int i = 0; i < N; i++) if (bi[i * 4] == leg[l]) { float y = v[i].y - road[t * L + l]; low = min(low, y); if (t && y < .3f && w[i].y - road[(t - 1) * L + l] < .3f) { slip += hypotf(v[i].x - w[i].x, v[i].z - w[i].z); n++; } }
			feet[(t * L + l) * 2] = low; feet[(t * L + l) * 2 + 1] = n ? slip / n : 0; }
		int T = N / 3;
		vector<V> mid(T); vector<float> rad(T);
		for (int i = 0; i < T; i++) { V m = (v[i * 3] + v[i * 3 + 1] + v[i * 3 + 2]) * (1 / 3.f); mid[i] = m; float r = 0; for (int k = 0; k < 3; k++) { V d = v[i * 3 + k] - m; r = max(r, dot(d, d)); } rad[i] = sqrtf(r); }
		for (int p = 0; p < P; p++) {
			float* q = &Q[((size_t)t * P + p) * 15]; float* o = &out[((size_t)t * P + p) * C];
			o[0] = 99; o[1] = -1; o[2] = o[3] = o[4] = 0; o[5] = 0;
			if (q[12] <= 0) continue;
			V c{q[0], q[1], q[2]}; V hs{q[12] / 2, q[13] / 2, q[14] / 2}; float R = sqrtf(dot(hs, hs));
			V X{q[3], q[6], q[9]}, Y{q[4], q[7], q[10]}, Z{q[5], q[8], q[11]};
			V pts[27]; int np = 0; for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) for (int z = -1; z < 2; z++) pts[np++] = c + X * (x * hs.x * .92f) + Y * (y * hs.y * .92f) + Z * (z * hs.z * .92f);
			vector<int> cand; for (int i = 0; i < T; i++) { V d = mid[i] - c; float r = 14 + rad[i]; if (dot(d, d) < r * r) cand.push_back(i); }
			float best = 1e9, deep = 0; int who = -1; V at{0, 0, 0};
			for (int j = 0; j < np; j++) { float b = 1e9; int bt = -1; V ba{0, 0, 0};
				for (int i : cand) { V d = mid[i] - pts[j]; float r = sqrtf(b) + rad[i]; if (b < 1e8 && dot(d, d) > r * r) continue; V n = near(pts[j], v[i * 3], v[i * 3 + 1], v[i * 3 + 2]); V e = n - pts[j]; float dd = dot(e, e); if (dd < b) b = dd, bt = i, ba = n; }
				if (bt < 0) continue; b = sqrtf(b);
				if (b < best) best = b, who = bt, at = ba;
				// Внутри: сколько граней насквозь по лучу вдоль чуть наклонённой X, со знаком.
				if (b < 5) { int s = 0; float py = pts[j].y + 1.3e-4f, pz = pts[j].z + 2.1e-4f, px = pts[j].x;
					for (int i = 0; i < T; i++) { if (fabsf(mid[i].y - py) > rad[i] || fabsf(mid[i].z - pz) > rad[i] || mid[i].x + rad[i] < px) continue; V A = v[i * 3], E = v[i * 3 + 1], G = v[i * 3 + 2];
						float e0 = (E.y - A.y) * (pz - A.z) - (E.z - A.z) * (py - A.y), e1 = (G.y - E.y) * (pz - E.z) - (G.z - E.z) * (py - E.y), e2 = (A.y - G.y) * (pz - G.z) - (A.z - G.z) * (py - G.y);
						if ((e0 > 0) != (e1 > 0) || (e1 > 0) != (e2 > 0)) continue; float x = (e1 * A.x + e2 * E.x + e0 * G.x) / (e0 + e1 + e2); if (x > px) s += e0 > 0 ? 1 : -1; }
					if (abs(s) > 0) deep = max(deep, b); if (j == 13 && s) o[5] = 1; } }
			o[0] = deep > 0 ? -deep : best; if (who >= 0) o[1] = bi[who * 3 * 4]; o[2] = at.x; o[3] = at.y; o[4] = at.z;
		}
	}
	f = fopen(a[2], "wb"); fwrite(out.data(), 4, out.size(), f); fwrite(feet.data(), 4, feet.size(), f); fclose(f);
}
