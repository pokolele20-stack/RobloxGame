#include <ctime>
#include <thread>
// Местный Roblox для зверей двора: Luau с настоящими Vector3 и CFrame, сетки зверей и вещей, замеры касаний и кадры без видеокарты.
// Собирает tools/lab/build.sh, сценарий tools/lab/main.luau. Ничего общего с самой игрой: её модули читаются из src как есть.
#include "lua.h"
#include "lualib.h"
#include "luacode.h"
#include "luacodegen.h"
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <map>
#include <sstream>
#include <string>
#include <vector>
using std::max; using std::min; using std::vector; using std::string;
struct V { float x, y, z; };
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static V operator*(V a, float k) { return {a.x * k, a.y * k, a.z * k}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static float len(V a) { return sqrtf(dot(a, a)); }
static V unit(V a) { float l = len(a); return l > 0 ? a * (1 / l) : V{NAN, NAN, NAN}; }
struct C { float x, y, z, r[9]; }; // r по строкам, как у Roblox
static const C ONE = {0, 0, 0, {1, 0, 0, 0, 1, 0, 0, 0, 1}};
static V rot(const C& c, V v) { return {c.r[0] * v.x + c.r[1] * v.y + c.r[2] * v.z, c.r[3] * v.x + c.r[4] * v.y + c.r[5] * v.z, c.r[6] * v.x + c.r[7] * v.y + c.r[8] * v.z}; }
static V tor(const C& c, V v) { return {c.r[0] * v.x + c.r[3] * v.y + c.r[6] * v.z, c.r[1] * v.x + c.r[4] * v.y + c.r[7] * v.z, c.r[2] * v.x + c.r[5] * v.y + c.r[8] * v.z}; }
static V pos(const C& c) { return {c.x, c.y, c.z}; }
static V app(const C& c, V v) { return rot(c, v) + pos(c); }
static C mul(const C& a, const C& b) { C o; V p = app(a, pos(b)); o.x = p.x; o.y = p.y; o.z = p.z; for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) o.r[i * 3 + j] = a.r[i * 3] * b.r[j] + a.r[i * 3 + 1] * b.r[3 + j] + a.r[i * 3 + 2] * b.r[6 + j]; return o; }
static C inv(const C& a) { C o; for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) o.r[i * 3 + j] = a.r[j * 3 + i]; V p = tor(a, pos(a)); o.x = -p.x; o.y = -p.y; o.z = -p.z; return o; }
static C axes(V p, V x, V y, V z) { return {p.x, p.y, p.z, {x.x, y.x, z.x, x.y, y.y, z.y, x.z, y.z, z.z}}; }
static C turn(V a, float t) { float s = sinf(t), c = cosf(t), k = 1 - c; return {0, 0, 0, {c + a.x * a.x * k, a.x * a.y * k - a.z * s, a.x * a.z * k + a.y * s, a.y * a.x * k + a.z * s, c + a.y * a.y * k, a.y * a.z * k - a.x * s, a.z * a.x * k - a.y * s, a.z * a.y * k + a.x * s, c + a.z * a.z * k}}; }
static C RX(float t) { return turn({1, 0, 0}, t); } static C RY(float t) { return turn({0, 1, 0}, t); } static C RZ(float t) { return turn({0, 0, 1}, t); }
struct Q { float w, x, y, z; };
static Q quat(const C& c) {
  const float* m = c.r; float t = m[0] + m[4] + m[8]; Q q;
  if (t > 0) { float s = sqrtf(t + 1) * 2; q = {s / 4, (m[7] - m[5]) / s, (m[2] - m[6]) / s, (m[3] - m[1]) / s}; }
  else if (m[0] > m[4] && m[0] > m[8]) { float s = sqrtf(1 + m[0] - m[4] - m[8]) * 2; q = {(m[7] - m[5]) / s, s / 4, (m[1] + m[3]) / s, (m[2] + m[6]) / s}; }
  else if (m[4] > m[8]) { float s = sqrtf(1 + m[4] - m[0] - m[8]) * 2; q = {(m[2] - m[6]) / s, (m[1] + m[3]) / s, s / 4, (m[5] + m[7]) / s}; }
  else { float s = sqrtf(1 + m[8] - m[0] - m[4]) * 2; q = {(m[3] - m[1]) / s, (m[2] + m[6]) / s, (m[5] + m[7]) / s, s / 4}; }
  float l = sqrtf(q.w * q.w + q.x * q.x + q.y * q.y + q.z * q.z); return {q.w / l, q.x / l, q.y / l, q.z / l};
}
static void setq(C& c, Q q) { float w = q.w, x = q.x, y = q.y, z = q.z; float r[9] = {1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y), 2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x), 2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)}; memcpy(c.r, r, sizeof r); }
static C lerp(const C& a, const C& b, float t) {
  C o; V p = pos(a) + (pos(b) - pos(a)) * t; o.x = p.x; o.y = p.y; o.z = p.z; Q p0 = quat(a), q = quat(b); float d = p0.w * q.w + p0.x * q.x + p0.y * q.y + p0.z * q.z;
  if (d < 0) { q = {-q.w, -q.x, -q.y, -q.z}; d = -d; } float k0 = 1 - t, k1 = t; if (d < .9995f) { float th = acosf(d), s = sinf(th); k0 = sinf((1 - t) * th) / s; k1 = sinf(t * th) / s; }
  Q r = {p0.w * k0 + q.w * k1, p0.x * k0 + q.x * k1, p0.y * k0 + q.y * k1, p0.z * k0 + q.z * k1}; float l = sqrtf(r.w * r.w + r.x * r.x + r.y * r.y + r.z * r.z); setq(o, {r.w / l, r.x / l, r.y / l, r.z / l}); return o;
}
static C lookAt(V p, V to, V up) { V z = unit(p - to), x = cross(up, z); if (len(x) < 1e-6f) x = {1, 0, 0}; x = unit(x); return axes(p, x, cross(z, x), z); }

// Привязка к Luau
enum { TAG = 5 };
static const char* ATOMS[] = {"Lerp", "Dot", "Cross", "Max", "Min", "Abs", "FuzzyEq", "Angle", "Floor", "Ceil", "Sign", "Inverse", "ToWorldSpace", "ToObjectSpace", "PointToWorldSpace", "PointToObjectSpace", "VectorToWorldSpace", "VectorToObjectSpace", "GetComponents", "components", "ToAxisAngle", "ToEulerAnglesXYZ", "ToEulerAnglesYXZ", "ToOrientation", "Orthonormalize", "ToEulerAngles"};
enum { aLerp, aDot, aCross, aMax, aMin, aAbs, aFuzzy, aAngle, aFloor, aCeil, aSign, aInverse, aTW, aTO, aPW, aPO, aVW, aVO, aGet, aComp, aAxis, aXYZ, aYXZ, aOri, aOrtho, aEuler };
static int16_t atom(lua_State*, const char* s, size_t l) { for (size_t i = 0; i < sizeof ATOMS / sizeof *ATOMS; i++) if (strlen(ATOMS[i]) == l && !memcmp(ATOMS[i], s, l)) return int16_t(i); return -1; }
static void pv(lua_State* L, V v) { lua_pushvector(L, v.x, v.y, v.z); }
static V gv(lua_State* L, int i) { const float* p = lua_tovector(L, i); if (!p) luaL_typeerror(L, i, "Vector3"); return {p[0], p[1], p[2]}; }
static void pc(lua_State* L, const C& c) { *(C*)lua_newuserdatataggedwithmetatable(L, sizeof(C), TAG) = c; }
static C& gc(lua_State* L, int i) { C* c = (C*)lua_touserdatatagged(L, i, TAG); if (!c) luaL_typeerror(L, i, "CFrame"); return *c; }
static float gn(lua_State* L, int i) { return float(luaL_checknumber(L, i)); }
static float on(lua_State* L, int i, float d) { return float(luaL_optnumber(L, i, d)); }
static int vIndex(lua_State* L) {
  V v = gv(L, 1); const char* k = luaL_checkstring(L, 2);
  if (!strcmp(k, "Magnitude")) lua_pushnumber(L, len(v)); else if (!strcmp(k, "Unit")) pv(L, unit(v));
  else if (!strcmp(k, "X") || !strcmp(k, "x")) lua_pushnumber(L, v.x); else if (!strcmp(k, "Y") || !strcmp(k, "y")) lua_pushnumber(L, v.y); else if (!strcmp(k, "Z") || !strcmp(k, "z")) lua_pushnumber(L, v.z);
  else luaL_error(L, "%s is not a valid member of Vector3", k); return 1;
}
static int vCall(lua_State* L) {
  int a; const char* n = lua_namecallatom(L, &a); V v = gv(L, 1);
  switch (a) {
    case aLerp: { float t = gn(L, 3); pv(L, v + (gv(L, 2) - v) * t); return 1; }
    case aDot: lua_pushnumber(L, dot(v, gv(L, 2))); return 1; case aCross: pv(L, cross(v, gv(L, 2))); return 1;
    case aMax: { V b = gv(L, 2); pv(L, {max(v.x, b.x), max(v.y, b.y), max(v.z, b.z)}); return 1; } case aMin: { V b = gv(L, 2); pv(L, {min(v.x, b.x), min(v.y, b.y), min(v.z, b.z)}); return 1; }
    case aAbs: pv(L, {fabsf(v.x), fabsf(v.y), fabsf(v.z)}); return 1; case aFloor: pv(L, {floorf(v.x), floorf(v.y), floorf(v.z)}); return 1; case aCeil: pv(L, {ceilf(v.x), ceilf(v.y), ceilf(v.z)}); return 1;
    case aFuzzy: lua_pushboolean(L, len(v - gv(L, 2)) <= on(L, 3, 1e-5f) * (1 + len(v))); return 1;
    case aAngle: { V b = gv(L, 2); float t = atan2f(len(cross(v, b)), dot(v, b)); if (lua_isvector(L, 3) && dot(gv(L, 3), cross(v, b)) < 0) t = -t; lua_pushnumber(L, t); return 1; }
  }
  luaL_error(L, "%s is not a valid method of Vector3", n ? n : "?"); return 0;
}
static int vNew(lua_State* L) { lua_pushvector(L, on(L, 1, 0), on(L, 2, 0), on(L, 3, 0)); return 1; }
static int cIndex(lua_State* L) {
  C& c = gc(L, 1); const char* k = luaL_checkstring(L, 2); const float* r = c.r;
#define IS(s) !strcmp(k, s)
  if (IS("Position") || IS("p")) pv(L, pos(c)); else if (IS("LookVector")) pv(L, {-r[2], -r[5], -r[8]}); else if (IS("RightVector") || IS("XVector")) pv(L, {r[0], r[3], r[6]}); else if (IS("UpVector") || IS("YVector")) pv(L, {r[1], r[4], r[7]}); else if (IS("ZVector")) pv(L, {r[2], r[5], r[8]});
  else if (IS("X")) lua_pushnumber(L, c.x); else if (IS("Y")) lua_pushnumber(L, c.y); else if (IS("Z")) lua_pushnumber(L, c.z); else if (IS("Rotation")) { C o = c; o.x = o.y = o.z = 0; pc(L, o); }
  else luaL_error(L, "%s is not a valid member of CFrame", k); return 1;
}
static int cCall(lua_State* L) {
  int a; const char* n = lua_namecallatom(L, &a); C& c = gc(L, 1);
  switch (a) {
    case aInverse: pc(L, inv(c)); return 1; case aLerp: pc(L, lerp(c, gc(L, 2), gn(L, 3))); return 1; case aTW: pc(L, mul(c, gc(L, 2))); return 1; case aTO: pc(L, mul(inv(c), gc(L, 2))); return 1;
    case aPW: pv(L, app(c, gv(L, 2))); return 1; case aPO: pv(L, tor(c, gv(L, 2) - pos(c))); return 1; case aVW: pv(L, rot(c, gv(L, 2))); return 1; case aVO: pv(L, tor(c, gv(L, 2))); return 1;
    case aGet: case aComp: { float o[12] = {c.x, c.y, c.z}; memcpy(o + 3, c.r, 36); for (float x : o) lua_pushnumber(L, x); return 12; }
    case aAxis: { Q q = quat(c); if (q.w < 0) q = {-q.w, -q.x, -q.y, -q.z}; V v = {q.x, q.y, q.z}; float s = len(v); pv(L, s > 1e-7f ? v * (1 / s) : V{1, 0, 0}); lua_pushnumber(L, 2 * atan2f(s, q.w)); return 2; }
    case aXYZ: case aEuler: lua_pushnumber(L, atan2f(-c.r[5], c.r[8])); lua_pushnumber(L, asinf(max(-1.f, min(1.f, c.r[2])))); lua_pushnumber(L, atan2f(-c.r[1], c.r[0])); return 3;
    case aYXZ: case aOri: lua_pushnumber(L, asinf(max(-1.f, min(1.f, -c.r[5])))); lua_pushnumber(L, atan2f(c.r[2], c.r[8])); lua_pushnumber(L, atan2f(c.r[3], c.r[4])); return 3;
    case aOrtho: { C o = c; setq(o, quat(c)); pc(L, o); return 1; }
    case aFuzzy: { C& b = gc(L, 2); float d = fabsf(c.x - b.x) + fabsf(c.y - b.y) + fabsf(c.z - b.z); for (int i = 0; i < 9; i++) d += fabsf(c.r[i] - b.r[i]); lua_pushboolean(L, d < 12 * on(L, 3, 1e-5f)); return 1; }
  }
  luaL_error(L, "%s is not a valid method of CFrame", n ? n : "?"); return 0;
}
static int cMul(lua_State* L) { C& c = gc(L, 1); if (lua_isvector(L, 2)) pv(L, app(c, gv(L, 2))); else pc(L, mul(c, gc(L, 2))); return 1; }
static int cAdd(lua_State* L) { C c = gc(L, 1); V v = gv(L, 2); c.x += v.x; c.y += v.y; c.z += v.z; pc(L, c); return 1; }
static int cSub(lua_State* L) { C c = gc(L, 1); V v = gv(L, 2); c.x -= v.x; c.y -= v.y; c.z -= v.z; pc(L, c); return 1; }
static int cEq(lua_State* L) { C* a = (C*)lua_touserdatatagged(L, 1, TAG); C* b = (C*)lua_touserdatatagged(L, 2, TAG); lua_pushboolean(L, a && b && !memcmp(a, b, sizeof(C))); return 1; }
static int cNew(lua_State* L) {
  int n = lua_gettop(L); C c = ONE;
  if (n >= 1 && lua_isvector(L, 1)) { V p = gv(L, 1); if (n >= 2 && lua_isvector(L, 2)) c = lookAt(p, gv(L, 2), {0, 1, 0}); else { c.x = p.x; c.y = p.y; c.z = p.z; } }
  else if (n >= 3) { c.x = gn(L, 1); c.y = gn(L, 2); c.z = gn(L, 3); if (n >= 12) for (int i = 0; i < 9; i++) c.r[i] = gn(L, 4 + i); else if (n == 7) setq(c, {gn(L, 7), gn(L, 4), gn(L, 5), gn(L, 6)}); }
  pc(L, c); return 1;
}
static int cXYZ(lua_State* L) { pc(L, mul(mul(RX(on(L, 1, 0)), RY(on(L, 2, 0))), RZ(on(L, 3, 0)))); return 1; }
static int cYXZ(lua_State* L) { pc(L, mul(mul(RY(on(L, 2, 0)), RX(on(L, 1, 0))), RZ(on(L, 3, 0)))); return 1; }
static int cEuler(lua_State* L) { const char* o = luaL_optstring(L, 4, "XYZ"); C c = ONE; for (; *o; o++) c = mul(c, *o == 'X' ? RX(gn(L, 1)) : *o == 'Y' ? RY(gn(L, 2)) : RZ(gn(L, 3))); pc(L, c); return 1; }
static int cAxisA(lua_State* L) { V a = gv(L, 1); pc(L, len(a) > 0 ? turn(unit(a), gn(L, 2)) : ONE); return 1; }
static int cLookAt(lua_State* L) { pc(L, lookAt(gv(L, 1), gv(L, 2), lua_isvector(L, 3) ? gv(L, 3) : V{0, 1, 0})); return 1; }
static int cAlong(lua_State* L) { V p = gv(L, 1); pc(L, lookAt(p, p + gv(L, 2), lua_isvector(L, 3) ? gv(L, 3) : V{0, 1, 0})); return 1; }
static int cMatrix(lua_State* L) { V x = gv(L, 2), y = gv(L, 3); pc(L, axes(gv(L, 1), x, y, lua_isvector(L, 4) ? gv(L, 4) : unit(cross(x, y)))); return 1; }
static int cBetween(lua_State* L) { V a = unit(gv(L, 1)), b = unit(gv(L, 2)), x = cross(a, b); float s = len(x); pc(L, s > 1e-6f ? turn(x * (1 / s), atan2f(s, dot(a, b))) : ONE); return 1; }

// Сетки: зверь гнётся по костям, часть вещи жёсткая, вокруг неё сетка расстояний до поверхности (внутри минус).
struct Mesh { vector<string> bones; vector<V> home, p; vector<int> b, tri, own; vector<float> w; vector<unsigned char> col; vector<float> sdf; V lo; int n[3] = {0, 0, 0}; string path; };
static vector<Mesh> meshes; static std::map<string, int> known;
struct Slot { int mesh = -1; bool rigid = false; C at, back; V k; vector<V> p, was; bool two = false; };
static std::map<int, Slot> slots;
static const float CELL = .15f, BAND = 1.2f;
static float triDist(V p, V a, V b, V c) {
  V ab = b - a, ac = c - a, ap = p - a; float d1 = dot(ab, ap), d2 = dot(ac, ap); if (d1 <= 0 && d2 <= 0) return len(ap);
  V bp = p - b; float d3 = dot(ab, bp), d4 = dot(ac, bp); if (d3 >= 0 && d4 <= d3) return len(bp); float vc = d1 * d4 - d3 * d2; if (vc <= 0 && d1 >= 0 && d3 <= 0) return len(ap - ab * (d1 / (d1 - d3)));
  V cp = p - c; float d5 = dot(ab, cp), d6 = dot(ac, cp); if (d6 >= 0 && d5 <= d6) return len(cp); float vb = d5 * d2 - d1 * d6; if (vb <= 0 && d2 >= 0 && d6 <= 0) return len(ap - ac * (d2 / (d2 - d6)));
  float va = d3 * d6 - d5 * d4; if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) return len(bp - (c - b) * ((d4 - d3) / (d4 - d3 + d5 - d6))); V n = cross(ab, ac); return fabsf(dot(ap, n)) / max(1e-9f, len(n));
}
static void field(Mesh& m) {
  if (m.n[0]) return; string f = m.path + ".sdf"; { std::ifstream in(f, std::ios::binary); if (in) { in.read((char*)&m.lo, 12); in.read((char*)m.n, 12); m.sdf.resize(size_t(m.n[0]) * m.n[1] * m.n[2]); in.read((char*)m.sdf.data(), m.sdf.size() * 4); if (in) return; } }
  V lo = {1e9, 1e9, 1e9}, hi = {-1e9, -1e9, -1e9}; for (V p : m.p) { lo = {min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)}; hi = {max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)}; }
  lo = lo - V{BAND, BAND, BAND}; hi = hi + V{BAND, BAND, BAND}; m.lo = lo; m.n[0] = int((hi.x - lo.x) / CELL) + 2; m.n[1] = int((hi.y - lo.y) / CELL) + 2; m.n[2] = int((hi.z - lo.z) / CELL) + 2;
  int X = m.n[0], Y = m.n[1], Z = m.n[2]; m.sdf.assign(size_t(X) * Y * Z, BAND); vector<unsigned char> in(m.sdf.size(), 0);
  auto id = [&](int x, int y, int z) { return (size_t(y) * Z + z) * X + x; };
  for (size_t t = 0; t < m.tri.size(); t += 3) { V a = m.p[m.tri[t]], b = m.p[m.tri[t + 1]], c = m.p[m.tri[t + 2]]; if (len(cross(b - a, c - a)) < 1e-7f) continue;
    int q[3][2]; float A[3] = {a.x, a.y, a.z}, B[3] = {b.x, b.y, b.z}, D[3] = {c.x, c.y, c.z}, O[3] = {lo.x, lo.y, lo.z};
    for (int i = 0; i < 3; i++) { q[i][0] = max(0, int((min(A[i], min(B[i], D[i])) - BAND - O[i]) / CELL)); q[i][1] = min(m.n[i] - 1, int((max(A[i], max(B[i], D[i])) + BAND - O[i]) / CELL) + 1); }
    for (int y = q[1][0]; y <= q[1][1]; y++) for (int z = q[2][0]; z <= q[2][1]; z++) for (int x = q[0][0]; x <= q[0][1]; x++) { float d = triDist(lo + V{x * CELL, y * CELL, z * CELL}, a, b, c); float& s = m.sdf[id(x, y, z)]; if (d < s) s = d; } }
  // Внутри: телесный угол, под которым из ячейки видна вся шкурка, больше половины полного. Лучи врали: шкурки вещей местами не замкнуты. Снизу вещи открыты, низ закрывает отражение в снегу.
  float floor = lo.y + BAND; auto angle = [&](V q) { double w = 0; for (size_t t = 0; t < m.tri.size(); t += 3) { V a = m.p[m.tri[t]] - q, b = m.p[m.tri[t + 1]] - q, c = m.p[m.tri[t + 2]] - q; float A = len(a), B = len(b), C = len(c); w += atan2f(dot(a, cross(b, c)), A * B * C + dot(a, b) * C + dot(b, c) * A + dot(c, a) * B); } return w; };
  auto part = [&](int from, int step) { for (int y = from; y < Y; y += step) for (int z = 0; z < Z; z++) for (int x = 0; x < X; x++) { V q = lo + V{x * CELL, y * CELL, z * CELL}; if (q.y >= floor && fabs(angle(q) + angle({q.x, 2 * floor - q.y, q.z})) > M_PI) in[id(x, y, z)] = 1; } };
  vector<std::thread> all; for (int i = 0; i < 4; i++) all.emplace_back(part, i, 4); for (auto& q : all) q.join();
  for (size_t i = 0; i < in.size(); i++) if (in[i]) m.sdf[i] = -m.sdf[i];
  std::ofstream o(f, std::ios::binary); o.write((char*)&m.lo, 12); o.write((char*)m.n, 12); o.write((char*)m.sdf.data(), m.sdf.size() * 4);
}
static float sample(const Mesh& m, V p) { // расстояние до поверхности, дальше BAND: BAND
  float x = (p.x - m.lo.x) / CELL, y = (p.y - m.lo.y) / CELL, z = (p.z - m.lo.z) / CELL; int i = int(floorf(x)), j = int(floorf(y)), k = int(floorf(z)); if (i < 0 || j < 0 || k < 0 || i >= m.n[0] - 1 || j >= m.n[1] - 1 || k >= m.n[2] - 1) return BAND;
  float a = x - i, b = y - j, c = z - k; int X = m.n[0], Z = m.n[2]; auto s = [&](int i, int j, int k) { return m.sdf[(size_t(j) * Z + k) * X + i]; };
  return ((s(i, j, k) * (1 - a) + s(i + 1, j, k) * a) * (1 - c) + (s(i, j, k + 1) * (1 - a) + s(i + 1, j, k + 1) * a) * c) * (1 - b) + ((s(i, j + 1, k) * (1 - a) + s(i + 1, j + 1, k) * a) * (1 - c) + (s(i, j + 1, k + 1) * (1 - a) + s(i + 1, j + 1, k + 1) * a) * c) * b;
}
static float away(const Slot& s, V p) { V q = tor(s.at, p - pos(s.at)); q = {q.x / s.k.x, q.y / s.k.y, q.z / s.k.z}; return sample(meshes[s.mesh], q) * min(s.k.x, min(s.k.y, s.k.z)); }
static Slot& slot(lua_State* L, int i) { auto f = slots.find(luaL_checkinteger(L, i)); if (f == slots.end() || f->second.mesh < 0) luaL_error(L, "пустое место %d", luaL_checkinteger(L, i)); return f->second; }
static int lMesh(lua_State* L) {
  string path = luaL_checkstring(L, 1); auto f = known.find(path); int id;
  if (f != known.end()) id = f->second; else {
    std::ifstream in(path, std::ios::binary); if (!in) luaL_error(L, "нет сетки %s", path.c_str()); int n[3]; in.read((char*)n, 12); Mesh m; m.path = path;
    for (int i = 0; i < n[2]; i++) { char q[24]; V h; in.read(q, 24); in.read((char*)&h, 12); m.bones.push_back(string(q, strnlen(q, 24))); m.home.push_back(h); }
    m.p.resize(n[0]); m.b.resize(n[0] * 4); m.w.resize(n[0] * 4); m.tri.resize(n[1] * 3); m.col.resize(n[1] * 12); in.read((char*)m.p.data(), n[0] * 12); in.read((char*)m.b.data(), n[0] * 16); in.read((char*)m.w.data(), n[0] * 16); in.read((char*)m.tri.data(), n[1] * 12); in.read((char*)m.col.data(), n[1] * 12);
    m.own.resize(n[0]); for (int i = 0; i < n[0]; i++) { int k = 0; for (int j = 1; j < 4; j++) if (m.w[i * 4 + j] > m.w[i * 4 + k]) k = j; m.own[i] = m.b[i * 4 + k]; }
    id = int(meshes.size()); meshes.push_back(m); known[path] = id; }
  lua_pushinteger(L, id); lua_newtable(L); for (size_t i = 0; i < meshes[id].bones.size(); i++) { lua_pushstring(L, meshes[id].bones[i].c_str()); lua_rawseti(L, -2, int(i) + 1); } return 2;
}
static int lBody(lua_State* L) { // место, сетка, размер, места костей по порядку сетки
  Slot& s = slots[luaL_checkinteger(L, 1)]; int id = luaL_checkinteger(L, 2); float k = gn(L, 3); Mesh& m = meshes[id]; vector<C> c(m.bones.size()); for (size_t i = 0; i < c.size(); i++) { lua_rawgeti(L, 4, int(i) + 1); c[i] = gc(L, -1); lua_pop(L, 1); }
  if (s.mesh == id) s.was = s.p; else s.was.clear(); s.mesh = id; s.rigid = false; s.p.resize(m.p.size());
  for (size_t i = 0; i < m.p.size(); i++) { V o = {0, 0, 0}; for (int j = 0; j < 4; j++) { float w = m.w[i * 4 + j]; if (w > 0) { int b = m.b[i * 4 + j]; o = o + app(c[b], (m.p[i] - m.home[b]) * k) * w; } } s.p[i] = o; } if (s.was.empty()) s.was = s.p; return 0;
}
static int lRigid(lua_State* L) { Slot& s = slots[luaL_checkinteger(L, 1)]; s.mesh = luaL_checkinteger(L, 2); s.rigid = true; s.at = gc(L, 3); s.k = lua_isvector(L, 4) ? gv(L, 4) : V{1, 1, 1}; s.two = lua_toboolean(L, 5); field(meshes[s.mesh]); s.p.clear(); return 0; }
static int lClear(lua_State* L) { if (lua_isnoneornil(L, 1)) slots.clear(); else slots.erase(luaL_checkinteger(L, 1)); return 0; }
// Самая глубокая или самая близкая точка зверя к вещи: расстояние (минус внутри), точка, номер кости. Четвёртым: только эта кость, со знаком минус: всё, кроме перечисленных строкой номеров.
static int lGap(lua_State* L) {
  Slot &a = slot(L, 1), &b = slot(L, 2); int only = int(luaL_optinteger(L, 3, 0)); vector<char> skip; if (lua_istable(L, 4)) { skip.assign(meshes[a.mesh].bones.size() + 1, 0); for (size_t i = 1; i < skip.size(); i++) { lua_rawgeti(L, 4, int(i)); skip[i] = lua_toboolean(L, -1); lua_pop(L, 1); } }
  const Mesh& m = meshes[a.mesh]; float best = BAND; int at = -1; vector<int> far; for (size_t i = 0; i < a.p.size(); i++) { int o = m.own[i] + 1; if ((only && o != only) || (!skip.empty() && skip[o])) continue; float d = away(b, a.p[i]); if (d < best) { best = d; at = int(i); } if (d < -.97f * BAND * min(b.k.x, min(b.k.y, b.k.z))) far.push_back(int(i)); }
  // Глубже, чем видит сетка расстояний: честно, до ближайшего треугольника. Точек много, берётся не больше сорока.
  if (!far.empty()) { const Mesh& s = meshes[b.mesh]; size_t step = max<size_t>(1, far.size() / 40); float k = min(b.k.x, min(b.k.y, b.k.z)); for (size_t j = 0; j < far.size(); j += step) { V q = tor(b.at, a.p[far[j]] - pos(b.at)); q = {q.x / b.k.x, q.y / b.k.y, q.z / b.k.z}; float d = 1e9; for (size_t t = 0; t < s.tri.size(); t += 3) d = min(d, triDist(q, s.p[s.tri[t]], s.p[s.tri[t + 1]], s.p[s.tri[t + 2]])); if (-d * k < best) { best = -d * k; at = far[j]; } } }
  lua_pushnumber(L, best); if (at < 0) return 1; pv(L, a.p[at]); lua_pushinteger(L, m.own[at] + 1); return 3;
}
// Честное расстояние от вершин зверя (кости списком номеров) до поверхности вещи, как бы она ни была сжата: зверь, вещь, кости, дальше не искать -> расстояние (0: внутри), номер кости.
static int lClose(lua_State* L) {
  Slot &a = slot(L, 1), &b = slot(L, 2); const Mesh &m = meshes[a.mesh], &s = meshes[b.mesh]; float best = gn(L, 4); int at = 0; vector<char> ask(m.bones.size() + 1, 0);
  for (int i = 1; i <= lua_objlen(L, 3); i++) { lua_rawgeti(L, 3, i); ask[lua_tointeger(L, -1)] = 1; lua_pop(L, 1); }
  vector<V> q; V low = {1e9, 1e9, 1e9}, high = {-1e9, -1e9, -1e9}; for (V p : s.p) { V w = app(b.at, {p.x * b.k.x, p.y * b.k.y, p.z * b.k.z}); q.push_back(w); low = {min(low.x, w.x), min(low.y, w.y), min(low.z, w.z)}; high = {max(high.x, w.x), max(high.y, w.y), max(high.z, w.z)}; }
  for (size_t i = 0; i < a.p.size(); i++) { if (!ask[m.own[i] + 1]) continue; V p = a.p[i], d = {max(0.f, max(low.x - p.x, p.x - high.x)), max(0.f, max(low.y - p.y, p.y - high.y)), max(0.f, max(low.z - p.z, p.z - high.z))}; if (len(d) >= best) continue;
    if (away(b, p) < 0) { best = 0; at = m.own[i] + 1; break; }
    for (size_t t = 0; t < s.tri.size(); t += 3) { float g = triDist(p, q[s.tri[t]], q[s.tri[t + 1]], q[s.tri[t + 2]]); if (g < best) { best = g; at = m.own[i] + 1; } } }
  lua_pushnumber(L, best); lua_pushinteger(L, at); return 2;
}
// Два зверя: на сколько твёрдое одного зашло в твёрдое другого (места, мягкие кости обоих таблицами). Внутри: телесный угол по шкуре, глубина: до ближайшего треугольника, чья сторона смотрит наружу.
static vector<char> table(lua_State* L, int i, size_t n) { vector<char> t(n + 1, 0); if (lua_istable(L, i)) for (size_t j = 1; j <= n; j++) { lua_rawgeti(L, i, int(j)); t[j] = lua_toboolean(L, -1); lua_pop(L, 1); } return t; }
static float wind(const vector<V>& p, const vector<int>& tri, V q) { float w = 0; for (size_t t = 0; t < tri.size(); t += 3) { V a = p[tri[t]] - q, b = p[tri[t + 1]] - q, c = p[tri[t + 2]] - q; float A = len(a), B = len(b), C = len(c); w += atan2f(dot(a, cross(b, c)), A * B * C + dot(a, b) * C + dot(b, c) * A + dot(c, a) * B); } return fabsf(w) * 2; }
static int lClash(lua_State* L) {
  Slot* s[2] = {&slot(L, 1), &slot(L, 2)}; vector<char> soft[2]; V lo[2], hi[2]; float best = 0; V where = {0, 0, 0}; int bone[2] = {0, 0};
  for (int k = 0; k < 2; k++) { const Mesh& m = meshes[s[k]->mesh]; soft[k] = table(L, 3 + k, m.bones.size()); lo[k] = {1e9, 1e9, 1e9}; hi[k] = {-1e9, -1e9, -1e9}; for (size_t i = 0; i < s[k]->p.size(); i++) { if (soft[k][m.own[i] + 1]) continue; V p = s[k]->p[i]; lo[k] = {min(lo[k].x, p.x), min(lo[k].y, p.y), min(lo[k].z, p.z)}; hi[k] = {max(hi[k].x, p.x), max(hi[k].y, p.y), max(hi[k].z, p.z)}; } }
  V l = {max(lo[0].x, lo[1].x), max(lo[0].y, lo[1].y), max(lo[0].z, lo[1].z)}, h = {min(hi[0].x, hi[1].x), min(hi[0].y, hi[1].y), min(hi[0].z, hi[1].z)}; if (l.x >= h.x || l.y >= h.y || l.z >= h.z) return 0;
  for (int k = 0; k < 2; k++) {
    const Mesh &m = meshes[s[k]->mesh], &o = meshes[s[1 - k]->mesh]; const vector<V>& P = s[1 - k]->p; vector<int> near;
    for (size_t i = 0; i < s[k]->p.size(); i++) { V p = s[k]->p[i]; if (!soft[k][m.own[i] + 1] && p.x > l.x && p.y > l.y && p.z > l.z && p.x < h.x && p.y < h.y && p.z < h.z) near.push_back(int(i)); }
    size_t step = max<size_t>(1, near.size() / 160); vector<std::pair<float, int>> d(o.tri.size() / 3);
    for (size_t j = 0; j < near.size(); j += step) { V q = s[k]->p[near[j]]; if (wind(P, o.tri, q) < 6.283f) continue;
      for (size_t t = 0; t < d.size(); t++) d[t] = {triDist(q, P[o.tri[t * 3]], P[o.tri[t * 3 + 1]], P[o.tri[t * 3 + 2]]), int(t)};
      size_t many = min<size_t>(40, d.size()); std::partial_sort(d.begin(), d.begin() + many, d.end()); if (d[0].first <= best && d[many - 1].first <= best) continue;
      for (size_t t = 0; t < many; t++) { int e = d[t].second * 3; V a = P[o.tri[e]], b = P[o.tri[e + 1]], c = P[o.tri[e + 2]], n = cross(b - a, c - a); float g = len(n); if (g < 1e-9f) continue; if (t + 1 < many && wind(P, o.tri, (a + b + c) * (1.f / 3) + n * (.06f / g)) > 6.283f) continue;
        int own = o.own[o.tri[e]] + 1; if (!soft[1 - k][own] && d[t].first > best) { best = d[t].first; where = q; bone[k] = m.own[near[j]] + 1; bone[1 - k] = own; } break; } } }
  if (best <= 0) return 0; lua_pushnumber(L, best); pv(L, where); lua_pushinteger(L, bone[0]); lua_pushinteger(L, bone[1]); return 4;
}
// Размах: копит по ломтям в 2 stud вдоль оси места (точка, поворот, вперёд от -50) края по x и низ для каждого класса костей: 1 тело, 2 крыло, 3 мягкое.
// Без места: отдаёт строкой "ломоть лево право низ,..." по классам через | и начинает заново.
static float reach[3][40][3]; static bool reached = false;
static int lSpan(lua_State* L) {
  if (!reached) { for (auto& k : reach) for (auto& q : k) q[0] = 1e9f, q[1] = -1e9f, q[2] = 1e9f; reached = true; }
  if (lua_gettop(L) == 0) { string out; char b[80]; for (int k = 0; k < 3; k++) { if (k) out += "|"; for (int i = 0; i < 40; i++) if (reach[k][i][0] < 1e8f) { snprintf(b, 80, "%d %.1f %.1f %.1f,", i, reach[k][i][0], reach[k][i][1], reach[k][i][2]); out += b; } } reached = false; lua_pushstring(L, out.c_str()); return 1; }
  Slot& a = slot(L, 1); const Mesh& m = meshes[a.mesh]; V o = gv(L, 2); float w = float(luaL_checknumber(L, 3)), s = sinf(w), c = cosf(w); vector<int> kind(m.bones.size() + 1, 0);
  for (size_t j = 1; j <= m.bones.size(); j++) { lua_rawgeti(L, 4, int(j)); kind[j] = lua_tointeger(L, -1); lua_pop(L, 1); }
  auto put = [&](int k, float x, float y, float z) { int i = std::max(0, std::min(39, int(floorf((z + 50) / 2)))); float* q = reach[k - 1][i]; q[0] = min(q[0], x); q[1] = max(q[1], x); q[2] = min(q[2], y); };
  for (size_t t = 0; t < m.tri.size(); t += 3) for (int e = 0; e < 3; e++) { int i = m.tri[t + e], j = m.tri[t + (e + 1) % 3]; if (i > j) continue; V p = a.p[i] - o, d = a.p[j] - a.p[i]; int k = kind[m.own[i] + 1], n = std::max(1, int(ceilf(sqrtf(dot(d, d)))));
    for (int u = 0; u <= n; u++) { V q = {p.x + d.x * u / n, p.y + d.y * u / n, p.z + d.z * u / n}; put(k, c * q.x - s * q.z, q.y, s * q.x + c * q.z); } }
  return 0;
}
// Как далеко твёрдое зверя ушло вдоль направления внутри коробки (забор, край двора).
static int lWall(lua_State* L) { Slot& a = slot(L, 1); const Mesh& m = meshes[a.mesh]; V lo = gv(L, 2), hi = gv(L, 3), dir = gv(L, 4); auto soft = table(L, 5, m.bones.size()); float best = -1e9; int at = -1; for (size_t i = 0; i < a.p.size(); i++) { V p = a.p[i]; if (soft[m.own[i] + 1] || p.x < lo.x || p.y < lo.y || p.z < lo.z || p.x > hi.x || p.y > hi.y || p.z > hi.z) continue; float d = dot(p, dir); if (d > best) { best = d; at = int(i); } } if (at < 0) return 0; lua_pushnumber(L, best); lua_pushinteger(L, m.own[at] + 1); return 2; }
// Отдельные детали сетки (куски, связанные вершинами): шипы, когти, шерсть. На сколько каждая отстоит от ближайшей точки любой другой; воткнута или внутри: 0.
struct Bits { vector<int> of; vector<vector<int>> pts, tris; }; static std::map<int, Bits> bits;
static const Bits& bitsOf(int id) {
  auto f = bits.find(id); if (f != bits.end()) return f->second;
  const Mesh& m = meshes[id]; std::map<std::array<int, 3>, int> weld; vector<int> up(m.p.size()); auto root = [&](int i) { while (up[i] != i) i = up[i] = up[up[i]]; return i; };
  for (size_t i = 0; i < m.p.size(); i++) { V p = m.p[i]; up[i] = weld.insert({{int(lroundf(p.x * 1000)), int(lroundf(p.y * 1000)), int(lroundf(p.z * 1000))}, int(i)}).first->second; }
  for (size_t t = 0; t < m.tri.size(); t += 3) { up[root(m.tri[t])] = root(m.tri[t + 1]); up[root(m.tri[t + 1])] = root(m.tri[t + 2]); }
  Bits b; b.of.resize(m.p.size()); std::map<int, int> num; for (size_t i = 0; i < m.p.size(); i++) { int r = root(int(i)); auto q = num.insert({r, int(num.size())}); if (q.second) { b.pts.push_back({}); b.tris.push_back({}); } b.of[i] = q.first->second; b.pts[b.of[i]].push_back(int(i)); }
  for (size_t t = 0; t < m.tri.size(); t += 3) b.tris[b.of[m.tri[t]]].push_back(int(t)); return bits[id] = b;
}
static float edgeDist(V a, V b, V c, V d) { // два отрезка
  V u = b - a, v = d - c, w = a - c; float A = dot(u, u), E = dot(v, v), F = dot(v, w), s = 0, t = 0; if (A < 1e-12f || E < 1e-12f) return 1e9; float C0 = dot(u, w), B = dot(u, v), D = A * E - B * B;
  s = D > 1e-12f ? max(0.f, min(1.f, (B * F - C0 * E) / D)) : 0; t = (B * s + F) / E; if (t < 0) { t = 0; s = max(0.f, min(1.f, -C0 / A)); } else if (t > 1) { t = 1; s = max(0.f, min(1.f, (B - C0) / A)); } return len(w + u * s - v * t);
}
static bool pierce(V a, V b, V p, V q, V r) { // отрезок протыкает треугольник
  V n = cross(q - p, r - p); float x = dot(a - p, n), y = dot(b - p, n); if (x * y > 0 || x == y) return false; V h = a + (b - a) * (x / (x - y)); return dot(cross(q - p, h - p), n) >= 0 && dot(cross(r - q, h - q), n) >= 0 && dot(cross(p - r, h - r), n) >= 0;
}
static int lBits(lua_State* L) { // место -> расстояния по порядку деталей
  Slot& s = slot(L, 1); const Mesh& m = meshes[s.mesh]; const Bits& b = bitsOf(s.mesh); struct Box { V lo, hi; }; size_t n = b.pts.size(); vector<Box> bt(m.tri.size() / 3), bp(n, {{1e9, 1e9, 1e9}, {-1e9, -1e9, -1e9}});
  auto grow = [](Box& q, V p) { q.lo = {min(q.lo.x, p.x), min(q.lo.y, p.y), min(q.lo.z, p.z)}; q.hi = {max(q.hi.x, p.x), max(q.hi.y, p.y), max(q.hi.z, p.z)}; };
  auto far = [](const Box& p, const Box& q) { V d = {max(0.f, max(p.lo.x - q.hi.x, q.lo.x - p.hi.x)), max(0.f, max(p.lo.y - q.hi.y, q.lo.y - p.hi.y)), max(0.f, max(p.lo.z - q.hi.z, q.lo.z - p.hi.z))}; return len(d); };
  for (size_t t = 0; t < bt.size(); t++) { bt[t] = {{1e9, 1e9, 1e9}, {-1e9, -1e9, -1e9}}; for (int j = 0; j < 3; j++) grow(bt[t], s.p[m.tri[t * 3 + j]]); } for (size_t i = 0; i < s.p.size(); i++) grow(bp[b.of[i]], s.p[i]);
  lua_newtable(L); vector<std::pair<float, int>> near;
  for (size_t i = 0; i < n; i++) {
    near.clear(); for (size_t j = 0; j < n; j++) if (j != i) near.push_back({far(bp[i], bp[j]), int(j)}); std::sort(near.begin(), near.end()); float best = 1e9;
    for (auto& q : near) { if (q.first >= best || best <= 0) break; for (int y : b.tris[q.second]) { if (far(bp[i], bt[y / 3]) >= best) continue; V Y[3] = {s.p[m.tri[y]], s.p[m.tri[y + 1]], s.p[m.tri[y + 2]]};
      for (int x : b.tris[i]) { if (far(bt[x / 3], bt[y / 3]) >= best) continue; V X[3] = {s.p[m.tri[x]], s.p[m.tri[x + 1]], s.p[m.tri[x + 2]]};
        for (int j = 0; j < 3 && best > 0; j++) { if (pierce(X[j], X[(j + 1) % 3], Y[0], Y[1], Y[2]) || pierce(Y[j], Y[(j + 1) % 3], X[0], X[1], X[2])) { best = 0; break; } best = min(best, min(triDist(X[j], Y[0], Y[1], Y[2]), triDist(Y[j], X[0], X[1], X[2]))); for (int k = 0; k < 3; k++) best = min(best, edgeDist(X[j], X[(j + 1) % 3], Y[k], Y[(k + 1) % 3])); } if (best <= 0) break; } if (best <= 0) break; } }
    if (best > .05f && best < 1e8f) { V c = {0, 0, 0}; for (int p : b.pts[i]) c = c + s.p[p]; c = c * (1.f / b.pts[i].size()); // целиком внутри другой детали: телесный угол вокруг середины
      for (auto& q : near) { if (q.first > 0) break; float sum = 0; for (int y : b.tris[q.second]) { V A = s.p[m.tri[y]] - c, B = s.p[m.tri[y + 1]] - c, D = s.p[m.tri[y + 2]] - c; float l = len(A), k = len(B), r = len(D); sum += 2 * atan2f(dot(A, cross(B, D)), l * k * r + dot(A, B) * r + dot(A, D) * k + dot(B, D) * l); } if (fabsf(sum) > 6.283f) { best = 0; break; } } }
    lua_pushnumber(L, best); lua_rawseti(L, -2, int(i) + 1);
  } return 1;
}
static int lBit(lua_State* L) { // сетка, деталь -> кость, вершин, середина и размер в покое (в размере сетки)
  int id = luaL_checkinteger(L, 1); const Mesh& m = meshes[id]; const vector<int>& q = bitsOf(id).pts[luaL_checkinteger(L, 2) - 1]; vector<float> w(m.bones.size()); V c = {0, 0, 0}, lo = {1e9, 1e9, 1e9}, hi = {-1e9, -1e9, -1e9};
  for (int i : q) { V p = m.p[i]; c = c + p; lo = {min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)}; hi = {max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)}; for (int j = 0; j < 4; j++) w[m.b[i * 4 + j]] += m.w[i * 4 + j]; }
  lua_pushstring(L, m.bones[std::max_element(w.begin(), w.end()) - w.begin()].c_str()); lua_pushinteger(L, int(q.size())); pv(L, c * (1.f / q.size())); pv(L, hi - lo); return 4;
}
static int lCpu(lua_State* L) { timespec t; clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t); lua_pushnumber(L, t.tv_sec + t.tv_nsec * 1e-9); return 1; } // секунды процессора, соседи по машине не мешают
static int lNear(lua_State* L) { lua_pushnumber(L, away(slot(L, 2), gv(L, 1))); return 1; } // точка до вещи
static int lLow(lua_State* L) { // нижняя вершина зверя или одной его кости
  Slot& a = slot(L, 1); int only = int(luaL_optinteger(L, 2, 0)); const Mesh& m = meshes[a.mesh]; int at = -1; for (size_t i = 0; i < a.p.size(); i++) if ((!only || m.own[i] + 1 == only) && (at < 0 || a.p[i].y < a.p[at].y)) at = int(i);
  if (at < 0) return 0; pv(L, a.p[at]); lua_pushinteger(L, m.own[at] + 1); lua_pushinteger(L, at + 1); return 3;
}
// Чем лежит: края по x и z всех вершин, что касаются снега (высота третьим) или вещей 11..10+n. Кости из списка не в счёт.
static int lBase(lua_State* L) {
  Slot& a = slot(L, 1); const Mesh& m = meshes[a.mesh]; vector<char> skip(m.bones.size() + 1, 0); for (size_t i = 1; i < skip.size(); i++) { lua_rawgeti(L, 2, int(i)); skip[i] = lua_toboolean(L, -1); lua_pop(L, 1); }
  float y = gn(L, 3); int n = luaL_checkinteger(L, 4); float x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9;
  for (size_t i = 0; i < a.p.size(); i++) { if (skip[m.own[i] + 1]) continue; V q = a.p[i]; bool on = q.y < y + .2f; for (int j = 1; j <= n && !on; j++) on = away(slots[10 + j], q) < .2f; if (on) { x0 = min(x0, q.x); x1 = max(x1, q.x); z0 = min(z0, q.z); z1 = max(z1, q.z); } }
  if (x1 < x0) return 0; lua_pushnumber(L, x0); lua_pushnumber(L, x1); lua_pushnumber(L, z0); lua_pushnumber(L, z1); return 4;
}
static int lHard(lua_State* L) { // нижняя вершина без костей из списка (номер -> true)
  Slot& a = slot(L, 1); const Mesh& m = meshes[a.mesh]; vector<char> skip(m.bones.size() + 1); for (size_t i = 0; i < skip.size(); i++) { lua_rawgeti(L, 2, int(i) + 1); skip[i] = lua_toboolean(L, -1); lua_pop(L, 1); }
  int at = -1; for (size_t i = 0; i < a.p.size(); i++) if (!skip[m.own[i]] && (at < 0 || a.p[i].y < a.p[at].y)) at = int(i);
  if (at < 0) return 0; pv(L, a.p[at]); lua_pushinteger(L, m.own[at] + 1); return 2;
}
static int lMass(lua_State* L) { // середина веса: шкура по площади, крылья и хвост считаются как есть
  Slot& a = slot(L, 1); const Mesh& m = meshes[a.mesh]; V sum{0, 0, 0}; float all = 0;
  for (size_t i = 0; i + 2 < m.tri.size(); i += 3) { V p = a.p[m.tri[i]], q = a.p[m.tri[i + 1]], r = a.p[m.tri[i + 2]]; float w = len(cross(q - p, r - p)); sum = sum + (p + q + r) * (w / 3); all += w; }
  pv(L, sum * (1 / max(1e-6f, all))); return 1;
}
static int lVertex(lua_State* L) { Slot& a = slot(L, 1); pv(L, a.p[luaL_checkinteger(L, 2) - 1]); return 1; }
static int lMoved(lua_State* L) { // самая прыткая точка за кадр и чья она
  Slot& a = slot(L, 1); const Mesh& m = meshes[a.mesh]; float d = 0; int at = 0; for (size_t i = 0; i < a.p.size(); i += 3) { float s = len(a.p[i] - a.was[i]); if (s > d) d = s, at = int(i); } lua_pushnumber(L, d); lua_pushinteger(L, m.own[at] + 1); return 2;
}
static int lBox(lua_State* L) { Slot& a = slot(L, 1); V lo = {1e9, 1e9, 1e9}, hi = {-1e9, -1e9, -1e9}; for (V p : a.p) { lo = {min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)}; hi = {max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)}; } pv(L, lo); pv(L, hi); return 2; }
static int lTop(lua_State* L) { // верх вещи под точкой, не выше третьего числа. nil: мимо
  Slot& s = slot(L, 1); V p = gv(L, 2); const Mesh& m = meshes[s.mesh]; float best = -1e9; vector<V> q(m.p.size()); for (size_t i = 0; i < q.size(); i++) q[i] = app(s.at, {m.p[i].x * s.k.x, m.p[i].y * s.k.y, m.p[i].z * s.k.z});
  for (size_t t = 0; t < m.tri.size(); t += 3) { V a = q[m.tri[t]], b = q[m.tri[t + 1]], c = q[m.tri[t + 2]]; float D = (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z); if (fabsf(D) < 1e-9f) continue; float u = ((p.x - a.x) * (c.z - a.z) - (c.x - a.x) * (p.z - a.z)) / D, v = ((b.x - a.x) * (p.z - a.z) - (p.x - a.x) * (b.z - a.z)) / D; if (u < 0 || v < 0 || u + v > 1) continue; float y = a.y + u * (b.y - a.y) + v * (c.y - a.y); if (y <= p.y && y > best) best = y; }
  if (best < -1e8) return 0; lua_pushnumber(L, best); return 1;
}
// Кадр: солнце с тенью, свет неба, снег в клетку. Рисует вдвое крупнее и сжимает.
struct Shot { int w, h; vector<unsigned char> rgb; }; static Shot sheet;
struct Tri { V a, b, c, n; unsigned char col[3][4]; }; static vector<Tri> scene; struct Dot { V p; float r; unsigned char c[3]; float a; }; static vector<Dot> dots;
static int lDraw(lua_State* L) { Slot& s = slot(L, 1); const Mesh& m = meshes[s.mesh]; vector<V> q; if (s.rigid) { q.resize(m.p.size()); for (size_t i = 0; i < q.size(); i++) q[i] = app(s.at, {m.p[i].x * s.k.x, m.p[i].y * s.k.y, m.p[i].z * s.k.z}); } const vector<V>& p = s.rigid ? q : s.p;
  for (size_t t = 0; t < m.tri.size(); t += 3) { Tri r; r.a = p[m.tri[t]]; r.b = p[m.tri[t + 1]]; r.c = p[m.tri[t + 2]]; r.n = cross(r.b - r.a, r.c - r.a); float l = len(r.n); if (l < 1e-9f) continue; r.n = r.n * (1 / l); memcpy(r.col, &m.col[t * 4], 12); scene.push_back(r); } return 0; }
static int lDot(lua_State* L) { unsigned c = unsigned(strtoul(luaL_checkstring(L, 3), nullptr, 16)); dots.push_back({gv(L, 1), gn(L, 2), {(unsigned char)(c >> 16), (unsigned char)(c >> 8), (unsigned char)c}, on(L, 4, 1)}); return 0; }
static int lSheet(lua_State* L) { sheet.w = luaL_checkinteger(L, 1); sheet.h = luaL_checkinteger(L, 2); sheet.rgb.assign(size_t(sheet.w) * sheet.h * 3, 245); return 0; }
static int lSave(lua_State* L) { std::ofstream o(luaL_checkstring(L, 1), std::ios::binary); o << "P6\n" << sheet.w << " " << sheet.h << "\n255\n"; o.write((char*)sheet.rgb.data(), sheet.rgb.size()); return 0; }
static int lShoot(lua_State* L) { // x, y, w, h на листе, камера, угол, высота снега
  int ox = luaL_checkinteger(L, 1), oy = luaL_checkinteger(L, 2), W = luaL_checkinteger(L, 3) * 2, H = luaL_checkinteger(L, 4) * 2; C cam = gc(L, 5); float f = 1 / tanf(gn(L, 6) * 3.14159265f / 360) * H / 2, floorY = gn(L, 7);
  const int M = 1536; V sun = unit({-.45f, 1.f, .38f}), mid = lua_isvector(L, 8) ? gv(L, 8) : V{0, 0, 0}, sx = unit(cross({0, 1, 0}, sun)), sy = cross(sun, sx); float span = 34; vector<float> sm(size_t(M) * M, -1e9f);
  auto toSun = [&](V p) { p = p - mid; return V{(dot(p, sx) / span + 1) * M / 2, (dot(p, sy) / span + 1) * M / 2, dot(p, sun)}; };
  auto raster = [](V a, V b, V c, int W, int H, auto put) { float D = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y); if (fabsf(D) < 1e-9f) return; int x0 = max(0, int(ceilf(min(a.x, min(b.x, c.x)) - .5f))), x1 = min(W - 1, int(floorf(max(a.x, max(b.x, c.x)) - .5f))), y0 = max(0, int(ceilf(min(a.y, min(b.y, c.y)) - .5f))), y1 = min(H - 1, int(floorf(max(a.y, max(b.y, c.y)) - .5f)));
    for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) { float px = x + .5f, py = y + .5f, u = ((px - a.x) * (c.y - a.y) - (c.x - a.x) * (py - a.y)) / D, v = ((b.x - a.x) * (py - a.y) - (px - a.x) * (b.y - a.y)) / D; if (u >= 0 && v >= 0 && u + v <= 1) put(x, y, u, v); } };
  for (Tri& t : scene) { V a = toSun(t.a), b = toSun(t.b), c = toSun(t.c); raster(a, b, c, M, M, [&](int x, int y, float u, float v) { float z = a.z + u * (b.z - a.z) + v * (c.z - a.z); float& s = sm[size_t(y) * M + x]; if (z > s) s = z; }); }
  auto lit = [&](V p) { V q = toSun(p); float n = 0; for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) { int x = int(q.x) + i, y = int(q.y) + j; n += x < 0 || y < 0 || x >= M || y >= M || sm[size_t(y) * M + x] < q.z + .12f; } return n / 9; };
  vector<float> z(size_t(W) * H, 1e9f); vector<V> px(size_t(W) * H); V eye = pos(cam);
  for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { V d = rot(cam, {(x + .5f - W / 2.f) / f, -(y + .5f - H / 2.f) / f, -1}); V c = V{.55f, .75f, .97f} * (1 - .35f * y / H) + V{.35f, .2f, .02f} * (.35f * y / H); if (d.y < -1e-4f) { float t = (floorY - eye.y) / d.y; if (t > 0 && t < 400) { V p = eye + d * t; z[size_t(y) * W + x] = t; float g = fabsf(remainderf(p.x, 3.5f)) < .05f || fabsf(remainderf(p.z, 3.5f)) < .05f ? .93f : 1; float s = .62f + .38f * lit(p); c = V{.9f, .94f, 1.f} * (s * g); c.z = min(1.f, c.z * (1.08f - .08f * s)); } } px[size_t(y) * W + x] = c; }
  auto proj = [&](V p) { V q = tor(cam, p - eye); return V{W / 2.f + q.x / -q.z * f, H / 2.f - q.y / -q.z * f, -q.z}; };
  for (Tri& t : scene) { V a = proj(t.a), b = proj(t.b), c = proj(t.c); if (a.z < .3f || b.z < .3f || c.z < .3f) continue; if (dot(t.n, eye - t.a) < 0) continue; float nl = max(0.f, dot(t.n, sun)), sky = .5f + .5f * t.n.y;
    raster(a, b, c, W, H, [&](int x, int y, float u, float v) { float w0 = (1 - u - v) / a.z, w1 = u / b.z, w2 = v / c.z, d = 1 / (w0 + w1 + w2); float& o = z[size_t(y) * W + x]; if (d >= o) return; o = d; w0 *= d; w1 *= d; w2 *= d; V p = t.a * w0 + t.b * w1 + t.c * w2; float s = nl > 0 ? lit(p + t.n * .1f) : 0; bool glow = t.col[0][3]; float k = glow ? 1.15f : .42f + .22f * sky + .5f * nl * s;
      V c = {(t.col[0][0] * w0 + t.col[1][0] * w1 + t.col[2][0] * w2) / 255, (t.col[0][1] * w0 + t.col[1][1] * w1 + t.col[2][1] * w2) / 255, (t.col[0][2] * w0 + t.col[1][2] * w1 + t.col[2][2] * w2) / 255}; px[size_t(y) * W + x] = c * k; }); }
  for (Dot& q : dots) { V a = proj(q.p); if (a.z < .3f) continue; float r = q.r * f / a.z; for (int y = max(0, int(a.y - r)); y <= min(H - 1, int(a.y + r)); y++) for (int x = max(0, int(a.x - r)); x <= min(W - 1, int(a.x + r)); x++) if ((x - a.x) * (x - a.x) + (y - a.y) * (y - a.y) < r * r && a.z < z[size_t(y) * W + x] + .2f) { V& c = px[size_t(y) * W + x]; c = c * (1 - q.a) + V{q.c[0] / 255.f, q.c[1] / 255.f, q.c[2] / 255.f} * q.a; } }
  for (int y = 0; y < H / 2; y++) for (int x = 0; x < W / 2; x++) { if (ox + x >= sheet.w || oy + y >= sheet.h) continue; V c = (px[size_t(y * 2) * W + x * 2] + px[size_t(y * 2) * W + x * 2 + 1] + px[size_t(y * 2 + 1) * W + x * 2] + px[size_t(y * 2 + 1) * W + x * 2 + 1]) * .25f; unsigned char* o = &sheet.rgb[(size_t(oy + y) * sheet.w + ox + x) * 3]; o[0] = (unsigned char)(min(1.f, c.x) * 255); o[1] = (unsigned char)(min(1.f, c.y) * 255); o[2] = (unsigned char)(min(1.f, c.z) * 255); }
  scene.clear(); dots.clear(); return 0;
}
static int lRead(lua_State* L) { std::ifstream in(luaL_checkstring(L, 1), std::ios::binary); if (!in) return 0; std::stringstream s; s << in.rdbuf(); string t = s.str(); lua_pushlstring(L, t.data(), t.size()); return 1; }
static int lWrite(lua_State* L) { size_t n; const char* s = luaL_checklstring(L, 2, &n); std::ofstream o(luaL_checkstring(L, 1), std::ios::binary); o.write(s, n); return 0; }
static bool Luau_codegen_ok = false;
static bool compile(lua_State* L, const string& src, const char* name) {
  lua_CompileOptions o = {}; o.optimizationLevel = 1; o.debugLevel = 1; o.vectorLib = "Vector3"; o.vectorCtor = "new"; o.vectorType = "Vector3"; size_t n; char* b = luau_compile(src.data(), src.size(), &o, &n); bool ok = !luau_load(L, name, b, n, 0); free(b); if (ok && Luau_codegen_ok) luau_codegen_compile(L, -1); return ok;
}
static int lLoad(lua_State* L) { size_t n; const char* s = luaL_checklstring(L, 1, &n); if (compile(L, string(s, n), luaL_checkstring(L, 2))) return 1; lua_pushnil(L); lua_insert(L, -2); return 2; }
static void lib(lua_State* L, const char* name, const luaL_Reg* r) { lua_newtable(L); for (; r->name; r++) { lua_pushcfunction(L, r->func, r->name); lua_setfield(L, -2, r->name); } if (name) lua_setglobal(L, name); }
int main(int argc, char** argv) {
  lua_State* L = luaL_newstate(); Luau_codegen_ok = luau_codegen_supported(); if (Luau_codegen_ok) luau_codegen_create(L); luaL_openlibs(L); lua_callbacks(L)->useratom = atom;
  luaL_Reg vt[] = {{"__index", vIndex}, {"__namecall", vCall}, {0, 0}}, ct[] = {{"__index", cIndex}, {"__namecall", cCall}, {"__mul", cMul}, {"__add", cAdd}, {"__sub", cSub}, {"__eq", cEq}, {0, 0}};
  lua_pushvector(L, 0, 0, 0); lib(L, nullptr, vt); lua_pushstring(L, "Vector3"); lua_setfield(L, -2, "__type"); lua_setmetatable(L, -2); lua_pop(L, 1);
  lib(L, nullptr, ct); lua_pushstring(L, "CFrame"); lua_setfield(L, -2, "__type"); lua_setuserdatametatable(L, TAG);
  luaL_Reg vl[] = {{"new", vNew}, {0, 0}}; lib(L, nullptr, vl); struct { const char* n; V v; } k[] = {{"zero", {0, 0, 0}}, {"one", {1, 1, 1}}, {"xAxis", {1, 0, 0}}, {"yAxis", {0, 1, 0}}, {"zAxis", {0, 0, 1}}}; for (auto& q : k) { pv(L, q.v); lua_setfield(L, -2, q.n); } lua_setglobal(L, "Vector3");
  luaL_Reg cl[] = {{"new", cNew}, {"Angles", cXYZ}, {"fromEulerAnglesXYZ", cXYZ}, {"fromEulerAnglesYXZ", cYXZ}, {"fromOrientation", cYXZ}, {"fromEulerAngles", cEuler}, {"fromAxisAngle", cAxisA}, {"lookAt", cLookAt}, {"lookAlong", cAlong}, {"fromMatrix", cMatrix}, {"fromRotationBetweenVectors", cBetween}, {0, 0}}; lib(L, nullptr, cl); pc(L, ONE); lua_setfield(L, -2, "identity"); lua_setglobal(L, "CFrame");
  luaL_Reg ll[] = {{"read", lRead}, {"write", lWrite}, {"load", lLoad}, {"mesh", lMesh}, {"body", lBody}, {"rigid", lRigid}, {"clear", lClear}, {"gap", lGap}, {"close", lClose}, {"clash", lClash}, {"wall", lWall}, {"span", lSpan}, {"near", lNear}, {"cpu", lCpu}, {"bits", lBits}, {"bit", lBit}, {"low", lLow}, {"mass", lMass}, {"hard", lHard}, {"base", lBase}, {"vertex", lVertex}, {"moved", lMoved}, {"box", lBox}, {"top", lTop}, {"draw", lDraw}, {"dot", lDot}, {"sheet", lSheet}, {"save", lSave}, {"shoot", lShoot}, {0, 0}}; lib(L, "lab", ll);
  lua_newtable(L); for (int i = 2; i < argc; i++) { lua_pushstring(L, argv[i]); lua_rawseti(L, -2, i - 1); } lua_setglobal(L, "arg");
  std::ifstream in(argv[1]); std::stringstream s; s << in.rdbuf(); if (!compile(L, s.str(), "=main") || lua_pcall(L, 0, 0, 0)) { fprintf(stderr, "%s\n", lua_tostring(L, -1)); return 1; } return 0;
}
