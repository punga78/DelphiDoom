/*
 * portalgen.c - the REAL views through the portals and the mirrors of the renderer of Quake III (issue #254).
 *
 * build-portal.sh compiles in one translation unit renderer/tr_main.c (R_PlaneForSurface, R_GetPortalOrientations,
 * IsMirror, SurfIsOffscreen, R_MirrorPoint, R_MirrorVector, R_MirrorViewBySurface, R_SortDrawSurfs, R_RenderView),
 * renderer/tr_world.c and game/q_math.c as they are, renderer/tr_bsp.c (the real loaders of the world), and
 * RB_SurfaceFace, RB_SurfaceTriangles (renderer/tr_surface.c) and RB_BeginSurface (renderer/tr_shade.c) cut out
 * of their files by awk: SurfIsOffscreen tessellates the portal surface with them. bcc32c (clang, 32 bit), x87 code
 * with the precision control at 24 bits (as build-marks.sh: every operation rounded to a float); sin, cos and tan of
 * the C library run at 53 bits (pg_sin & c.), M_PI is the float constant of q_shared.h (math.h of bcc32c defines a
 * double one first). Checked: the same translation unit with frontgen.c gives front.golden.txt byte for byte.
 *
 * The shaders are not the ones of the game: shader k of the BSP (the first shader of the lump with that name) has
 * cullType k % 3, sort SS_OPAQUE and the sorted index P + (k * 3) % 8 + 1, where P is the number of the portal
 * shaders of the spec file; a portal shader ("portalshader <name> <portalRange>" in the spec) has cullType 0,
 * sort SS_PORTAL and the sorted index 1 + its place in the spec. Every shader has needsNormal (as R_FindShader of 1.32
 * makes them). The Delphi test makes the same table.
 *
 *     portalgen gen <map.bsp> <spec>            writes the cases: views at and around every portal face of the map,
 *                                               with the portal entities of the spec as CG_Portal makes them
 *     portalgen run <map.bsp> <spec> <cases>    runs R_RenderView for every case
 *     portalgen info <map.bsp> <spec>           the portal faces of the map (centre and plane)
 *     portalgen point <map.bsp> <spec> <x> <y> <z> <yaw> <pitch> <time>   one case for a viewpoint
 *
 * Spec: "portalshader <name> <portalRange>" and "portalent <origin x y z> <origin2 x y z> <yaw> <powerups> <frame>
 * <clientNum>": the entityState_t of a misc_portal_surface as locateCamera of g_misc.c fills it (yaw is the angle of
 * the camera for G_SetMovedir; a mirror has origin2 = origin and eventParm 0).
 * A case (floats as the 8 hex digits of their bits): "view <origin 3> <axis 9> <fovx> <fovy> <width> <height> <time>
 * <noportals> <portalonly> <fastsky> <n> [<origin 3> <oldorigin 3> <axis 9> <oldframe> <frame> <skinNum>] x n".
 * Output, per case: "case <n>", then per R_AddDrawSurfCmd (the view through the portal comes first): "cmd <isPortal>
 * <isMirror>", "or" (origin, axis), "pvs", "plane" (portalPlane), "clip" (the plane RB_BeginDrawingView gives to
 * glClipPlane), the frustum, the projection, zfar, visbounds, "count" and one "d <sort> <surface>" per drawSurf.
 *
 * Licensed under the GNU General Public License, version 2 or later (it includes code of the Quake III Arena GPL
 * Source Code, id Software).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <float.h>
#include <math.h>

#include "tr_local.h"

/* the library functions on doubles, at the precision of a double, as the C code they stand for */
static double pg_sin(double x) { unsigned cw = _control87(0, 0); double r; _control87(PC_53, MCW_PC); r = sin(x); _control87(cw, MCW_PC); return r; }
static double pg_cos(double x) { unsigned cw = _control87(0, 0); double r; _control87(PC_53, MCW_PC); r = cos(x); _control87(cw, MCW_PC); return r; }
static double pg_tan(double x) { unsigned cw = _control87(0, 0); double r; _control87(PC_53, MCW_PC); r = tan(x); _control87(cw, MCW_PC); return r; }
#undef M_PI
#define M_PI 3.14159265358979323846f
#define sin pg_sin
#define cos pg_cos
#define tan pg_tan

/* the rest of the renderer */
glconfig_t glConfig;
shaderCommands_t tess;
backEndState_t backEnd;
refimport_t ri;

#define CV(name) static cvar_t cv_##name; cvar_t *name = &cv_##name
CV(r_facePlaneCull); CV(r_nocull); CV(r_novis); CV(r_lockpvs); CV(r_showcluster); CV(r_znear); CV(r_drawworld);
CV(r_drawentities); CV(r_nocurves); CV(r_noportals); CV(r_portalOnly); CV(r_fastsky); CV(r_debugSurface);
CV(r_subdivisions); CV(r_mapOverBrightBits); CV(r_vertexLight); CV(r_fullbright); CV(r_singleShader); CV(r_lightmap);

void (*rb_surfaceTable[SF_NUM_SURFACE_TYPES])(void *);
void (APIENTRY *qglBegin)(GLenum mode);
void (APIENTRY *qglColor3f)(GLfloat red, GLfloat green, GLfloat blue);
void (APIENTRY *qglDepthRange)(GLclampd zNear, GLclampd zFar);
void (APIENTRY *qglEnd)(void);
void (APIENTRY *qglVertex3fv)(const GLfloat *v);

static void *ri_malloc(int n) { return calloc(1, n); }
static void ri_free(void *p) { free(p); }
static void *ri_hunk(int n, ha_pref p) { return calloc(1, n); }
static void ri_printf(int level, const char *fmt, ...) {}
static void ri_error(int level, const char *fmt, ...) {
	va_list a;
	va_start(a, fmt);
	vfprintf(stderr, fmt, a);
	va_end(a);
	exit(2);
}
void Com_Error(int level, const char *fmt, ...) { va_list a; va_start(a, fmt); vfprintf(stderr, fmt, a); va_end(a); exit(2); }
void Com_Printf(const char *fmt, ...) {}
void Com_Memset(void *dest, const int val, const size_t count) { memset(dest, val, count); }
void Com_Memcpy(void *dest, const void *src, const size_t count) { memcpy(dest, src, count); }
void R_SyncRenderThread(void) {}
image_t *R_CreateImage(const char *name, const byte *pic, int width, int height, qboolean mipmap, qboolean allowPicmip,
	int glWrapClampMode) { return NULL; }
void R_RemapShader(const char *oldShader, const char *newShader, const char *timeOffset) {}
model_t *R_AllocModel(void) { return NULL; }
void GL_Bind(image_t *image) {}
void GL_State(unsigned long stateVector) {}
void GL_Cull(int cullType) {}
void R_AddAnimSurfaces(trRefEntity_t *ent) {}
void R_AddMD3Surfaces(trRefEntity_t *ent) {}
void R_AddPolygonSurfaces(void) {}
void R_DlightBmodel(bmodel_t *bmodel) {}
model_t *R_GetModelByHandle(qhandle_t index) { return NULL; }
shader_t *R_GetShaderByHandle(qhandle_t hShader) { return tr.defaultShader; }
byte *CM_ClusterPVS(int cluster) { return NULL; }
void RB_CheckOverflow(int verts, int indexes) { fprintf(stderr, "tess overflow\n"); exit(2); }
void R_AddDrawSurfCmd(drawSurf_t *drawSurfs, int numDrawSurfs);

/* the made up shaders */
#define MAX_SPEC_PORTALS 16
static shader_t *g_shaders;
static int g_numShaders;
static dshader_t *g_lumpShaders;
static shader_t g_default, g_opaque;
static char g_portalNames[MAX_SPEC_PORTALS][MAX_QPATH];
static float g_portalRanges[MAX_SPEC_PORTALS];
static int g_numPortals;
static shader_t g_portalShaders[MAX_SPEC_PORTALS];

static int portal_index(const char *name) {
	int i;
	for (i = 0; i < g_numPortals; i++) {
		if (!strcmp(name, g_portalNames[i])) return i;
	}
	return -1;
}

shader_t *R_FindShader(const char *name, int lightmapIndex, qboolean mipRawImage) {
	int k;
	for (k = 0; k < g_numShaders; k++) {
		if (!strcmp(name, g_lumpShaders[k].shader)) {
			return &g_shaders[k];
		}
	}
	return &g_default;
}

#include "q_math.c"
#include "tr_main.c"
#include "tr_world.c"
#include "tr_bsp.c"
#include "rb_cut.c"

static void skip_surface(void *surface) {}
static unsigned bits(float f) { union { float f; unsigned u; } c; c.f = f; return c.u; }
static float unbits(unsigned u) { union { float f; unsigned u; } c; c.u = u; return c.f; }

static void read_spec(const char *path) {
	FILE *f = fopen(path, "r");
	char line[1024], name[MAX_QPATH];
	float range;
	if (!f) { fprintf(stderr, "no spec %s\n", path); exit(1); }
	while (fgets(line, sizeof(line), f)) {
		if (sscanf(line, "portalshader %63s %f", name, &range) == 2 && g_numPortals < MAX_SPEC_PORTALS) {
			strcpy(g_portalNames[g_numPortals], name);
			g_portalRanges[g_numPortals] = range;
			g_numPortals++;
		}
	}
	fclose(f);
}

static void load_map(const char *path) {
	FILE *f = fopen(path, "rb");
	long size;
	dheader_t *header;
	int k, i;
	if (!f) { fprintf(stderr, "no file %s\n", path); exit(1); }
	fseek(f, 0, SEEK_END); size = ftell(f); fseek(f, 0, SEEK_SET);
	fileBase = malloc(size);
	fread(fileBase, 1, size, f);
	fclose(f);
	header = (dheader_t *)fileBase;
	g_numShaders = header->lumps[LUMP_SHADERS].filelen / sizeof(dshader_t);
	g_lumpShaders = (dshader_t *)(fileBase + header->lumps[LUMP_SHADERS].fileofs);
	g_shaders = calloc(g_numShaders, sizeof(shader_t));
	g_opaque.sort = SS_OPAQUE;
	g_opaque.needsNormal = qtrue;
	g_default.sort = SS_OPAQUE;
	g_default.needsNormal = qtrue;
	g_default.defaultShader = qfalse;
	for (k = 0; k < g_numShaders; k++) {
		int first = k, j, p;
		for (j = 0; j < k; j++) {
			if (!strcmp(g_lumpShaders[j].shader, g_lumpShaders[k].shader)) { first = j; break; }
		}
		p = portal_index(g_lumpShaders[k].shader);
		g_shaders[k].needsNormal = qtrue;
		if (p >= 0) {
			g_shaders[k].cullType = CT_FRONT_SIDED;
			g_shaders[k].sort = SS_PORTAL;
			g_shaders[k].portalRange = g_portalRanges[p];
			g_shaders[k].sortedIndex = 1 + p;
		} else {
			g_shaders[k].cullType = first % 3;
			g_shaders[k].sort = SS_OPAQUE;
			g_shaders[k].sortedIndex = g_numPortals + (first * 3) % 8 + 1;
		}
	}
	for (i = 0; i < MAX_SHADERS; i++) {
		tr.sortedShaders[i] = &g_opaque;
	}
	tr.sortedShaders[0] = &g_default;
	for (i = 0; i < g_numPortals; i++) {
		g_portalShaders[i].sort = SS_PORTAL;
		g_portalShaders[i].portalRange = g_portalRanges[i];
		g_portalShaders[i].cullType = CT_FRONT_SIDED;
		g_portalShaders[i].needsNormal = qtrue;
		g_portalShaders[i].sortedIndex = 1 + i;
		tr.sortedShaders[1 + i] = &g_portalShaders[i];
	}
	tr.defaultShader = &g_default;
	R_LoadShaders(&header->lumps[LUMP_SHADERS]);
	R_LoadPlanes(&header->lumps[LUMP_PLANES]);
	R_LoadSurfaces(&header->lumps[LUMP_SURFACES], &header->lumps[LUMP_DRAWVERTS], &header->lumps[LUMP_DRAWINDEXES]);
	R_LoadMarksurfaces(&header->lumps[LUMP_LEAFSURFACES]);
	R_LoadNodesAndLeafs(&header->lumps[LUMP_NODES], &header->lumps[LUMP_LEAFS]);
	R_LoadVisibility(&header->lumps[LUMP_VISIBILITY]);
	s_worldData.numfogs = header->lumps[LUMP_FOGS].filelen / sizeof(dfog_t) + 1;
	s_worldData.fogs = calloc(s_worldData.numfogs, sizeof(fog_t));
	tr.world = &s_worldData;
	/* any other surface leaves tess empty here (the Delphi port does the same and counts it) */
	for (i = 0; i < SF_NUM_SURFACE_TYPES; i++) rb_surfaceTable[i] = skip_surface;
	rb_surfaceTable[SF_FACE] = (void (*)(void *))RB_SurfaceFace;
	rb_surfaceTable[SF_TRIANGLES] = (void (*)(void *))RB_SurfaceTriangles;
}

static int g_case;

void R_AddDrawSurfCmd(drawSurf_t *drawSurfs, int numDrawSurfs) {
	int i, k;
	viewParms_t *v = &tr.viewParms;
	float plane[4];
	printf("cmd %d %d\n", v->isPortal ? 1 : 0, v->isMirror ? 1 : 0);
	printf("or");
	for (k = 0; k < 3; k++) printf(" %08x", bits(v->or.origin[k]));
	for (i = 0; i < 3; i++) for (k = 0; k < 3; k++) printf(" %08x", bits(v->or.axis[i][k]));
	printf("\n");
	printf("pvs %08x %08x %08x\n", bits(v->pvsOrigin[0]), bits(v->pvsOrigin[1]), bits(v->pvsOrigin[2]));
	printf("plane %08x %08x %08x %08x\n", bits(v->portalPlane.normal[0]), bits(v->portalPlane.normal[1]),
		bits(v->portalPlane.normal[2]), bits(v->portalPlane.dist));
	/* RB_BeginDrawingView */
	plane[0] = v->portalPlane.normal[0];
	plane[1] = v->portalPlane.normal[1];
	plane[2] = v->portalPlane.normal[2];
	plane[3] = v->portalPlane.dist;
	{
		double plane2[4];
		plane2[0] = DotProduct (v->or.axis[0], plane);
		plane2[1] = DotProduct (v->or.axis[1], plane);
		plane2[2] = DotProduct (v->or.axis[2], plane);
		plane2[3] = DotProduct (plane, v->or.origin) - plane[3];
		printf("clip %08x %08x %08x %08x\n", bits((float)plane2[0]), bits((float)plane2[1]), bits((float)plane2[2]),
			bits((float)plane2[3]));
	}
	for (i = 0; i < 4; i++) {
		printf("frustum %d", i);
		for (k = 0; k < 3; k++) printf(" %08x", bits(v->frustum[i].normal[k]));
		printf(" %08x\n", bits(v->frustum[i].dist));
	}
	printf("proj");
	for (i = 0; i < 16; i++) printf(" %08x", bits(v->projectionMatrix[i]));
	printf("\n");
	printf("zfar %08x\n", bits(v->zFar));
	printf("visbounds");
	for (k = 0; k < 3; k++) printf(" %08x", bits(v->visBounds[0][k]));
	for (k = 0; k < 3; k++) printf(" %08x", bits(v->visBounds[1][k]));
	printf("\n");
	printf("count %d\n", numDrawSurfs);
	for (i = 0; i < numDrawSurfs; i++) {
		int index = -1;
		for (k = 0; k < s_worldData.numsurfaces; k++) {
			if (s_worldData.surfaces[k].data == drawSurfs[i].surface) { index = k; break; }
		}
		printf("d %08x %d\n", drawSurfs[i].sort, index);
	}
}

/* the portal entities of the spec, as CG_Portal of cg_ents.c makes the refEntity_t */
#define MAX_CASE_ENTITIES 16
static refEntity_t g_specEntities[MAX_CASE_ENTITIES];
static int g_numSpecEntities;

static void read_spec_entities(const char *path) {
	FILE *f = fopen(path, "r");
	char line[1024];
	while (fgets(line, sizeof(line), f)) {
		float o[3], o2[3], yaw;
		int powerups, frame, clientNum, eventParm;
		refEntity_t *ent;
		if (sscanf(line, "portalent %f %f %f %f %f %f %f %d %d %d", &o[0], &o[1], &o[2], &o2[0], &o2[1], &o2[2], &yaw,
				&powerups, &frame, &clientNum) != 10 || g_numSpecEntities >= MAX_CASE_ENTITIES) {
			continue;
		}
		if (o[0] == o2[0] && o[1] == o2[1] && o[2] == o2[2]) {
			eventParm = 0;
		} else {
			/* G_SetMovedir of the angles of the camera, then DirToByte */
			vec3_t angles, dir;
			VectorClear(angles);
			angles[YAW] = yaw;
			AngleVectors(angles, dir, NULL, NULL);
			eventParm = DirToByte(dir);
		}
		ent = &g_specEntities[g_numSpecEntities++];
		memset(ent, 0, sizeof(*ent));
		VectorCopy(o, ent->origin);
		VectorCopy(o2, ent->oldorigin);
		ByteToDir(eventParm, ent->axis[0]);
		PerpendicularVector(ent->axis[1], ent->axis[0]);
		VectorSubtract(vec3_origin, ent->axis[1], ent->axis[1]);
		CrossProduct(ent->axis[0], ent->axis[1], ent->axis[2]);
		ent->reType = RT_PORTALSURFACE;
		ent->oldframe = powerups;
		ent->frame = frame;
		ent->skinNum = clientNum / 256.0 * 360;
	}
	fclose(f);
}

static void face_centre(srfSurfaceFace_t *face, vec3_t centre) {
	int j;
	VectorClear(centre);
	for (j = 0; j < face->numPoints; j++) VectorAdd(centre, face->points[j], centre);
	VectorScale(centre, 1.0f / face->numPoints, centre);
}

static void print_case(const vec3_t origin, const vec3_t angles, int time, int noportals, int portalonly,
	int fastsky) {
	vec3_t axis[3];
	int i, k;
	AngleVectors(angles, axis[0], axis[1], axis[2]);
	printf("view %08x %08x %08x", bits(origin[0]), bits(origin[1]), bits(origin[2]));
	for (i = 0; i < 3; i++) for (k = 0; k < 3; k++) printf(" %08x", bits(axis[i][k]));
	/* fov 90 on 640 x 480 */
	printf(" %08x %08x 640 480 %d %d %d %d %d", bits(90.0f), bits(73.739795f), time, noportals, portalonly, fastsky,
		g_numSpecEntities);
	for (i = 0; i < g_numSpecEntities; i++) {
		refEntity_t *e = &g_specEntities[i];
		for (k = 0; k < 3; k++) printf(" %08x", bits(e->origin[k]));
		for (k = 0; k < 3; k++) printf(" %08x", bits(e->oldorigin[k]));
		for (k = 0; k < 9; k++) printf(" %08x", bits(e->axis[k / 3][k % 3]));
		printf(" %d %d %d", e->oldframe, e->frame, e->skinNum);
	}
	printf("\n");
}

static void generate(int info) {
	int i, n = 0;
	static const float distances[4] = { 48, 160, 400, 1200 };
	for (i = 0; i < s_worldData.numsurfaces; i++) {
		msurface_t *surf = &s_worldData.surfaces[i];
		srfSurfaceFace_t *face;
		vec3_t centre, origin, delta, angles, side;
		int d, l;
		if (*surf->data != SF_FACE || surf->shader->sort != SS_PORTAL) continue;
		face = (srfSurfaceFace_t *)surf->data;
		face_centre(face, centre);
		if (info) {
			printf("surface %d centre %g %g %g normal %g %g %g dist %g points %d\n", i, centre[0], centre[1], centre[2],
				face->plane.normal[0], face->plane.normal[1], face->plane.normal[2], face->plane.dist, face->numPoints);
			continue;
		}
		PerpendicularVector(side, face->plane.normal);
		/* in front, at four distances, straight and from the side; the time moves the swing of a camera */
		for (d = 0; d < 4; d++) {
			for (l = 0; l < 2; l++) {
				VectorMA(centre, distances[d], face->plane.normal, origin);
				VectorMA(origin, l * 0.5f * distances[d], side, origin);
				VectorSubtract(centre, origin, delta);
				vectoangles(delta, angles);
				print_case(origin, angles, 1000 * n + 250 * d, 0, 0, 0);
				n++;
			}
		}
		/* looking away, from behind, and the three cvars that turn the views off or the main one off */
		VectorMA(centre, 160, face->plane.normal, origin);
		VectorSubtract(origin, centre, delta);
		vectoangles(delta, angles);
		print_case(origin, angles, 5000, 0, 0, 0);
		VectorMA(centre, -160, face->plane.normal, origin);
		VectorSubtract(centre, origin, delta);
		vectoangles(delta, angles);
		print_case(origin, angles, 5000, 0, 0, 0);
		VectorMA(centre, 160, face->plane.normal, origin);
		VectorSubtract(centre, origin, delta);
		vectoangles(delta, angles);
		print_case(origin, angles, 7000, 1, 0, 0);
		print_case(origin, angles, 7000, 0, 1, 0);
		print_case(origin, angles, 7000, 0, 0, 1);
		print_case(origin, angles, 123456, 0, 0, 0);
	}
}

static int read_hex(char **p, unsigned *value) {
	int n = 0;
	if (sscanf(*p, " %x%n", value, &n) < 1) return 0;
	*p += n;
	return 1;
}

static int read_int(char **p, int *value) {
	int n = 0;
	if (sscanf(*p, " %d%n", value, &n) < 1) return 0;
	*p += n;
	return 1;
}

static float read_float(char **p) {
	unsigned u = 0;
	read_hex(p, &u);
	return unbits(u);
}

static void run(const char *casesPath) {
	FILE *cases = fopen(casesPath, "r");
	static char line[16384];
	static drawSurf_t drawSurfs[MAX_DRAWSURFS];
	static trRefEntity_t entities[MAX_CASE_ENTITIES];
	if (!cases) { fprintf(stderr, "no cases %s\n", casesPath); exit(1); }
	while (fgets(line, sizeof(line), cases)) {
		char *p;
		vec3_t origin, axis[3];
		float fovx, fovy;
		int width, height, time, noportals, portalonly, fastsky, count, i, k;
		viewParms_t parms;
		if (strncmp(line, "view ", 5)) continue;
		p = line + 4;
		for (k = 0; k < 3; k++) origin[k] = read_float(&p);
		for (i = 0; i < 3; i++) for (k = 0; k < 3; k++) axis[i][k] = read_float(&p);
		fovx = read_float(&p);
		fovy = read_float(&p);
		read_int(&p, &width); read_int(&p, &height); read_int(&p, &time);
		read_int(&p, &noportals); read_int(&p, &portalonly); read_int(&p, &fastsky); read_int(&p, &count);
		memset(entities, 0, sizeof(entities));
		for (i = 0; i < count && i < MAX_CASE_ENTITIES; i++) {
			refEntity_t *e = &entities[i].e;
			for (k = 0; k < 3; k++) e->origin[k] = read_float(&p);
			for (k = 0; k < 3; k++) e->oldorigin[k] = read_float(&p);
			for (k = 0; k < 9; k++) e->axis[k / 3][k % 3] = read_float(&p);
			read_int(&p, &e->oldframe); read_int(&p, &e->frame); read_int(&p, &e->skinNum);
			e->reType = RT_PORTALSURFACE;
		}
		cv_r_noportals.integer = noportals;
		cv_r_portalOnly.integer = portalonly;
		cv_r_fastsky.integer = fastsky;
		printf("case %d\n", g_case);
		/* RE_RenderScene */
		memset(&tr.refdef, 0, sizeof(tr.refdef));
		tr.refdef.x = 0; tr.refdef.y = 0; tr.refdef.width = width; tr.refdef.height = height;
		tr.refdef.fov_x = fovx; tr.refdef.fov_y = fovy;
		VectorCopy(origin, tr.refdef.vieworg);
		for (i = 0; i < 3; i++) VectorCopy(axis[i], tr.refdef.viewaxis[i]);
		tr.refdef.time = time;
		tr.refdef.floatTime = time * 0.001f;
		tr.refdef.numDrawSurfs = 0;
		tr.refdef.drawSurfs = drawSurfs;
		tr.refdef.num_entities = count;
		tr.refdef.entities = entities;
		memset(&parms, 0, sizeof(parms));
		parms.viewportX = 0;
		parms.viewportY = glConfig.vidHeight - (tr.refdef.y + tr.refdef.height);
		parms.viewportWidth = tr.refdef.width;
		parms.viewportHeight = tr.refdef.height;
		parms.isPortal = qfalse;
		parms.fovX = fovx; parms.fovY = fovy;
		VectorCopy(tr.refdef.vieworg, parms.or.origin);
		for (i = 0; i < 3; i++) VectorCopy(axis[i], parms.or.axis[i]);
		VectorCopy(tr.refdef.vieworg, parms.pvsOrigin);
		R_RenderView(&parms);
		g_case++;
	}
	fclose(cases);
}

int main(int argc, char **argv) {
	/* every operation of the x87 rounded to the 24 bits of a float (see the comment at the top) */
	_control87(PC_24, MCW_PC);
	ri.Printf = ri_printf;
	ri.Error = (void (*)(int, const char *, ...))ri_error;
	ri.Malloc = ri_malloc;
	ri.Free = ri_free;
	ri.Hunk_Alloc = ri_hunk;
	/* the defaults of the cvars of tr_init.c */
	cv_r_subdivisions.value = 4; cv_r_subdivisions.integer = 4;
	cv_r_mapOverBrightBits.integer = 2; tr.overbrightBits = 1;
	cv_r_facePlaneCull.integer = 1;
	cv_r_znear.value = 4; cv_r_znear.integer = 4;
	cv_r_drawworld.integer = 1;
	cv_r_drawentities.integer = 1;
	/* the cvar is new: its modified flag makes the first marking of the leafs happen */
	cv_r_showcluster.modified = qtrue;
	glConfig.vidHeight = 480;
	tr.viewCluster = -1;
	if (argc < 4) { fprintf(stderr, "portalgen gen|info <map.bsp> <spec> | run <map.bsp> <spec> <cases>\n"); return 1; }
	read_spec(argv[3]);
	load_map(argv[2]);
	if (!strcmp(argv[1], "point") && argc > 9) {
		/* one case for a viewpoint: x y z yaw pitch time */
		vec3_t origin, angles;
		read_spec_entities(argv[3]);
		origin[0] = (float)atof(argv[4]); origin[1] = (float)atof(argv[5]); origin[2] = (float)atof(argv[6]);
		angles[PITCH] = (float)atof(argv[8]); angles[YAW] = (float)atof(argv[7]); angles[ROLL] = 0;
		print_case(origin, angles, atoi(argv[9]), 0, 0, 0);
	} else if (!strcmp(argv[1], "gen") || !strcmp(argv[1], "info")) {
		read_spec_entities(argv[3]);
		generate(!strcmp(argv[1], "info"));
	} else if (argc > 4) {
		run(argv[4]);
	} else {
		return 1;
	}
	return 0;
}
