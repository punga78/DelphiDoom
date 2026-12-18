/*
 * colormapgen.c - the REAL R_SetColorMappings of renderer/tr_image.c of Quake III (issue #254, vid_restart of the
 * renderer).
 *
 * build-colormap.sh cuts the function out of tr_image.c (q3_colormap_real.inc, from its first line to its closing
 * brace, nothing is edited) and compiles it with this file, which gives it the globals it reads (tr, glConfig,
 * r_overBrightBits, r_gamma, r_intensity), ri.Cvar_Set and GLimp_SetGamma. The program writes two kinds of line:
 *
 *     bits <r_overBrightBits> <deviceSupportsGamma> <isFullscreen> <colorBits> -> <overbrightBits>
 *          <identityLight as hex> <identityLightByte> ramp <0|1>
 *     table <r_overBrightBits> <r_gamma as hex> <r_intensity as hex> -> <r_gamma after, hex> <r_intensity after,
 *          hex> sets <the Cvar_Set calls, or -> gamma <256 bytes as hex> intensity <256 bytes as hex>
 *
 * (each on one line). The table lines are those of a full screen with a gamma ramp and 32 bit colour, so the shift
 * of the gamma table is the r_overBrightBits given (0, 1, 2).
 *
 * Licensed under the GNU General Public License, version 2 or later (it includes code of the Quake III Arena GPL
 * Source Code, id Software).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

typedef unsigned char byte;
typedef enum { qfalse, qtrue } qboolean;

typedef struct {
	float value;
	int integer;
} cvar_t;

typedef struct {
	int overbrightBits;
	float identityLight;
	int identityLightByte;
} trGlobals_t;

typedef struct {
	qboolean deviceSupportsGamma;
	qboolean isFullscreen;
	int colorBits;
} glconfig_t;

typedef struct {
	void (*Cvar_Set)(const char *name, const char *value);
} refimport_t;

static trGlobals_t tr;
static glconfig_t glConfig;
static cvar_t s_overBrightBits, s_gamma, s_intensity;
static cvar_t *r_overBrightBits = &s_overBrightBits;
static cvar_t *r_gamma = &s_gamma;
static cvar_t *r_intensity = &s_intensity;
static byte s_gammatable[256];
static byte s_intensitytable[256];
static int g_rampSet;
static char g_sets[256];
static refimport_t ri;

static unsigned int FloatBits(float AValue)
{
	unsigned int bits;
	memcpy(&bits, &AValue, 4);
	return bits;
}

/* Cvar_Set: the value is read back as Cvar_Set2 does (atof, and the integer of it) */
static void FakeCvarSet(const char *name, const char *value)
{
	cvar_t *cv = NULL;
	if (strcmp(name, "r_gamma") == 0)
		cv = r_gamma;
	else if (strcmp(name, "r_intensity") == 0)
		cv = r_intensity;
	if (cv) {
		cv->value = (float)atof(value);
		cv->integer = atoi(value);
	}
	if (g_sets[0])
		strcat(g_sets, ",");
	strcat(g_sets, name);
	strcat(g_sets, "=");
	strcat(g_sets, value);
}

static void GLimp_SetGamma(unsigned char red[256], unsigned char green[256], unsigned char blue[256])
{
	(void)red; (void)green; (void)blue;
	g_rampSet = 1;
}

#include "q3_colormap_real.inc"

static void Prepare(int overBrightBits, float gamma, float intensity)
{
	s_overBrightBits.value = (float)overBrightBits;
	s_overBrightBits.integer = overBrightBits;
	s_gamma.value = gamma;
	s_gamma.integer = (int)gamma;
	s_intensity.value = intensity;
	s_intensity.integer = (int)intensity;
	g_rampSet = 0;
	g_sets[0] = 0;
	memset(&tr, 0, sizeof(tr));
}

static void PrintBytes(const byte *table)
{
	int i;
	for (i = 0; i < 256; i++)
		printf("%02x", table[i]);
}

int main(void)
{
	static const int bits[] = { -1, 0, 1, 2, 3 };
	static const int colors[] = { 16, 32 };
	static const float gammas[] = { 0.3f, 0.5f, 0.7f, 1.0f, 1.2f, 1.3f, 2.2f, 3.0f, 4.0f };
	static const float intensities[] = { 0.5f, 1.0f, 1.3f, 1.5f, 2.0f };
	int b, d, f, c, g, i;

	ri.Cvar_Set = FakeCvarSet;
	for (b = 0; b < 5; b++)
		for (d = 0; d < 2; d++)
			for (f = 0; f < 2; f++)
				for (c = 0; c < 2; c++) {
					Prepare(bits[b], 1.0f, 1.0f);
					glConfig.deviceSupportsGamma = d ? qtrue : qfalse;
					glConfig.isFullscreen = f ? qtrue : qfalse;
					glConfig.colorBits = colors[c];
					R_SetColorMappings();
					printf("bits %d %d %d %d -> %d %08x %d ramp %d\n", bits[b], d, f, colors[c], tr.overbrightBits,
						FloatBits(tr.identityLight), tr.identityLightByte, g_rampSet);
				}
	for (b = 0; b < 3; b++)
		for (g = 0; g < 9; g++)
			for (i = 0; i < 5; i++) {
				Prepare(b, gammas[g], intensities[i]);
				glConfig.deviceSupportsGamma = qtrue;
				glConfig.isFullscreen = qtrue;
				glConfig.colorBits = 32;
				R_SetColorMappings();
				printf("table %d %08x %08x -> %08x %08x sets %s gamma ", b, FloatBits(gammas[g]),
					FloatBits(intensities[i]), FloatBits(r_gamma->value), FloatBits(r_intensity->value),
					g_sets[0] ? g_sets : "-");
				PrintBytes(s_gammatable);
				printf(" intensity ");
				PrintBytes(s_intensitytable);
				printf("\n");
			}
	return 0;
}
