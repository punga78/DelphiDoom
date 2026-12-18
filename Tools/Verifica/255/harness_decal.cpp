// Issue #255 (Doom 3, phase 8, seventh slice): driver of the parity harness of the decals and overlays. Written for this repository
// (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with idMath::FtoiFast as rintf: the round to
// nearest of fistp) and with the REAL renderer code that Build-Harness-Decal.ps1 cuts out of Reference\doom3\neo at build time and
// puts where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   Model.h         silEdge_t, lightingCache_t, shadowCache_t, srfTriangles_t
//   Material.h      decalInfo_t
//   tr_main.cpp     R_AxisToModelMatrix, R_GlobalPointToLocal, R_GlobalPlaneToLocal
//   tr_trisurf.cpp  R_BoundTriSurf, R_DeriveFacePlanes
//   ModelDecal.h, ModelDecal.cpp, ModelOverlay.h, ModelOverlay.cpp   whole
// The model, the material, the view entity, the frame allocator and R_AddDrawSurf are fakes with the members the real code uses.
//
// Usage: harness_decal.exe <scenario.scn> <golden.txt>
//
// SCENARIO ('#' lines and empty lines are skipped):
//   material <name> <allowOverlays> <stay> <fade> s0 s1 s2 s3 e0 e1 e2 e3   a material
//   surface <material>                 a new surface of the model (the vertexes and triangles that follow are its own)
//   v x y z                            a vertex
//   t a b c                            a triangle
//   entity ox oy oz q                  the entity origin and q quarter turns about z (0..3)
//   force 0|1                          localInfo.force (a custom shader)
//   winding x y z s t                  a point of the winding of the next projection (four)
//   project <parallel> ox oy oz <fadeDepth> <startTime> <material>   CreateProjectionInfo, GlobalProjectionInfoToLocal and
//                                      CreateDecal on the chain (the head is made when there is none), then the chain
//   draw <time>                        AddDecalDrawSurf of every block of the chain at the time
//   remove <time>                      RemoveFadedDecals, then the chain
//   overlay a0 b0 c0 d0 a1 b1 c1 d1 <material>   CreateOverlay with the two local texture axes
//   pose <surface> <vertex> x y z      moves a vertex of the model (another pose), R_BoundTriSurf again
//   addoverlay                         AddOverlaySurfacesToModel on the model, then its overlay surfaces
// GOLDEN (floats as their bits, %08X): see the Print* functions.
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

// the collision harness of 108 has a reduced srfTriangles_t of its own: the real one gets another name here
#define srfTriangles_s hSrfTriangles_s
#define srfTriangles_t hSrfTriangles_t
#define modelSurface_s hModelSurface_s
#define modelSurface_t hModelSurface_t

static FILE *g_out;

// ------------------------------------------------------------------------------------------ the renderer types (real)

typedef int glIndex_t;
typedef struct dominantTri_s dominantTri_t;
struct vertCache_s;

@@MODEL_TYPES@@

@@DECALINFO_TYPE@@

// ------------------------------------------------------------------------------------------ fakes of the engine

class HMaterial {
public:
	char name[64];
	bool allowOverlays;
	decalInfo_t decalInfo;
	bool AllowOverlays( void ) const { return allowOverlays; }
	const decalInfo_t &GetDecalInfo( void ) const { return decalInfo; }
};
#define idMaterial HMaterial

typedef struct modelSurface_s {
	int id;
	const idMaterial *shader;
	srfTriangles_t *geometry;
} modelSurface_t;

typedef enum { DM_STATIC, DM_CACHED, DM_CONTINUOUS } dynamicModel_t;

// the static model: the members idRenderModelOverlay and idRenderModelDecal use
class HRenderModelStatic {
public:
	idList<modelSurface_t> surfaces;
	int overlaysAdded;
	HRenderModelStatic( void ) { overlaysAdded = 0; }
	int NumSurfaces( void ) const { return surfaces.Num(); }
	int NumBaseSurfaces( void ) const { return surfaces.Num() - overlaysAdded; }
	const modelSurface_t *Surface( int surfaceNum ) const { return &surfaces[surfaceNum]; }
	bool IsDefaultModel( void ) const { return false; }
	dynamicModel_t IsDynamicModel( void ) const { return DM_STATIC; }
	// idRenderModelStatic::FindSurfaceWithId, DeleteSurfaceWithId, DeleteSurfacesWithNegativeId (Model.cpp) without the free of the
	// geometry (the harness never frees)
	bool FindSurfaceWithId( int id, int &surfaceNum ) const {
		for ( int i = 0; i < surfaces.Num(); i++ ) {
			if ( surfaces[i].id == id ) {
				surfaceNum = i;
				return true;
			}
		}
		return false;
	}
	bool DeleteSurfaceWithId( int id ) {
		for ( int i = 0; i < surfaces.Num(); i++ ) {
			if ( surfaces[i].id == id ) {
				surfaces.RemoveIndex( i );
				return true;
			}
		}
		return false;
	}
	void DeleteSurfacesWithNegativeId( void ) {
		for ( int i = 0; i < surfaces.Num(); i++ ) {
			if ( surfaces[i].id < 0 ) {
				surfaces.RemoveIndex( i );
				i--;
			}
		}
	}
};
#define idRenderModel HRenderModelStatic
#define idRenderModelStatic HRenderModelStatic

struct HRenderEntity { int unused; };
#define renderEntity_t HRenderEntity
struct HEntityDef { HRenderEntity parms; };
struct HScreenRect { int x1, y1, x2, y2; };
typedef struct viewEntity_s {
	HEntityDef *entityDef;
	HScreenRect scissorRect;
} viewEntity_t;

struct HRenderView { int time; };
struct HViewDef { HRenderView renderView; };
struct HTr { HViewDef *viewDef; };
static HTr tr;

static std::vector<srfTriangles_t *> g_drawSurfs;
void *R_FrameAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
struct HVertexCache { struct vertCache_s *AllocFrameTemp( void *data, int bytes ) { return NULL; } };
static HVertexCache vertexCache;
void R_AddDrawSurf( const srfTriangles_t *tri, const viewEntity_t *space, const renderEntity_t *renderEntity, const idMaterial *shader,
		const HScreenRect &scissor ) {
	// the triangles of the decal at the time of the call: the vertexes are the block's own, they are copied here
	srfTriangles_t *copy = (srfTriangles_t *)calloc( 1, sizeof( srfTriangles_t ) );
	*copy = *tri;
	copy->verts = (idDrawVert *)calloc( tri->numVerts + 1, sizeof( idDrawVert ) );
	memcpy( copy->verts, tri->verts, tri->numVerts * sizeof( idDrawVert ) );
	copy->indexes = (glIndex_t *)calloc( tri->numIndexes + 1, sizeof( glIndex_t ) );
	memcpy( copy->indexes, tri->indexes, tri->numIndexes * sizeof( glIndex_t ) );
	g_drawSurfs.push_back( copy );
}

srfTriangles_t *R_AllocStaticTriSurf( void ) { return (srfTriangles_t *)calloc( 1, sizeof( srfTriangles_t ) ); }
void R_FreeStaticTriSurf( srfTriangles_t *tri ) {}
void R_FreeStaticTriSurfVertexCaches( srfTriangles_t *tri ) {}
void R_AllocStaticTriSurfVerts( srfTriangles_t *tri, int numVerts ) { tri->verts = (idDrawVert *)calloc( numVerts + 1, sizeof( idDrawVert ) ); }
void R_AllocStaticTriSurfIndexes( srfTriangles_t *tri, int numIndexes ) { tri->indexes = (glIndex_t *)calloc( numIndexes + 1, sizeof( glIndex_t ) ); }
void R_AllocStaticTriSurfPlanes( srfTriangles_t *tri, int numIndexes ) { tri->facePlanes = (idPlane *)calloc( numIndexes + 1, sizeof( idPlane ) ); }
class idDemoFile;

// ------------------------------------------------------------------------------------------ the real code

@@TRMAIN@@

@@TRISURF@@

#define private public
@@DECAL_H@@
@@OVERLAY_H@@
#undef private

@@DECAL_CPP@@

@@OVERLAY_CPP@@

// ------------------------------------------------------------------------------------------ the driver

static unsigned int Bits( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }

static void PrintPlane( const char *tag, int i, const idPlane &p ) {
	fprintf( g_out, "%s %d %08X %08X %08X %08X\n", tag, i, Bits( p[0] ), Bits( p[1] ), Bits( p[2] ), Bits( p[3] ) );
}

static void PrintBounds( const char *tag, const idBounds &b ) {
	fprintf( g_out, "%s %08X %08X %08X %08X %08X %08X\n", tag, Bits( b[0][0] ), Bits( b[0][1] ), Bits( b[0][2] ), Bits( b[1][0] ),
		Bits( b[1][1] ), Bits( b[1][2] ) );
}

static void PrintInfo( const char *prefix, const decalProjectionInfo_t &info ) {
	char tag[32];
	sprintf( tag, "%sBOUNDS", prefix );
	PrintBounds( tag, info.projectionBounds );
	sprintf( tag, "%sPLANE", prefix );
	for ( int i = 0; i < NUM_DECAL_BOUNDING_PLANES; i++ ) {
		PrintPlane( tag, i, info.boundingPlanes[i] );
	}
	sprintf( tag, "%sFADE", prefix );
	PrintPlane( tag, 0, info.fadePlanes[0] );
	PrintPlane( tag, 1, info.fadePlanes[1] );
	sprintf( tag, "%sAXIS", prefix );
	PrintPlane( tag, 0, info.textureAxis[0] );
	PrintPlane( tag, 1, info.textureAxis[1] );
	fprintf( g_out, "%sORIGIN %08X %08X %08X\n", prefix, Bits( info.projectionOrigin[0] ), Bits( info.projectionOrigin[1] ),
		Bits( info.projectionOrigin[2] ) );
}

static void PrintVert( const char *tag, const idDrawVert &v ) {
	fprintf( g_out, "%s %08X %08X %08X %08X %08X %d %d %d %d\n", tag, Bits( v.xyz[0] ), Bits( v.xyz[1] ), Bits( v.xyz[2] ), Bits( v.st[0] ),
		Bits( v.st[1] ), v.color[0], v.color[1], v.color[2], v.color[3] );
}

static void PrintChain( idRenderModelDecal *decals ) {
	int n = 0;
	for ( idRenderModelDecal *d = decals; d; d = d->Next() ) {
		n++;
	}
	fprintf( g_out, "CHAIN %d\n", n );
	n = 0;
	for ( idRenderModelDecal *d = decals; d; d = d->Next(), n++ ) {
		fprintf( g_out, "DECAL %d %s %d %d\n", n, d->material ? d->material->name : "-", d->tri.numVerts, d->tri.numIndexes );
		for ( int i = 0; i < d->tri.numVerts; i++ ) {
			PrintVert( "V", d->tri.verts[i] );
			fprintf( g_out, "FADE %08X\n", Bits( d->vertDepthFade[i] ) );
		}
		fprintf( g_out, "I" );
		for ( int i = 0; i < d->tri.numIndexes; i++ ) {
			fprintf( g_out, " %d", d->tri.indexes[i] );
		}
		fprintf( g_out, "\nTIME" );
		for ( int i = 0; i < d->tri.numIndexes; i++ ) {
			fprintf( g_out, " %d", d->indexStartTime[i] );
		}
		fprintf( g_out, "\n" );
	}
}

static void PrintOverlay( const idRenderModelOverlay &overlay ) {
	fprintf( g_out, "OVERLAY %d\n", overlay.materials.Num() );
	for ( int m = 0; m < overlay.materials.Num(); m++ ) {
		const overlayMaterial_t *mat = overlay.materials[m];
		fprintf( g_out, "OMAT %d %s %d\n", m, mat->material->name, mat->surfaces.Num() );
		for ( int s = 0; s < mat->surfaces.Num(); s++ ) {
			const overlaySurface_t *surf = mat->surfaces[s];
			fprintf( g_out, "OSURF %d %d %d %d\n", surf->surfaceNum, surf->surfaceId, surf->numVerts, surf->numIndexes );
			for ( int i = 0; i < surf->numVerts; i++ ) {
				fprintf( g_out, "OV %d %08X %08X\n", surf->verts[i].vertexNum, Bits( surf->verts[i].st[0] ), Bits( surf->verts[i].st[1] ) );
			}
			fprintf( g_out, "OI" );
			for ( int i = 0; i < surf->numIndexes; i++ ) {
				fprintf( g_out, " %d", surf->indexes[i] );
			}
			fprintf( g_out, "\n" );
		}
	}
}

static HMaterial *FindMaterial( std::vector<HMaterial *> &materials, const char *name ) {
	for ( size_t i = 0; i < materials.size(); i++ ) {
		if ( strcmp( materials[i]->name, name ) == 0 ) {
			return materials[i];
		}
	}
	printf( "unknown material %s\n", name );
	exit( 2 );
	return NULL;
}

static void FinishSurface( std::vector<idDrawVert> &verts, std::vector<glIndex_t> &indexes, HRenderModelStatic &model ) {
	if ( model.surfaces.Num() == 0 ) {
		return;
	}
	srfTriangles_t *tri = model.surfaces[model.surfaces.Num() - 1].geometry;
	if ( tri->verts != NULL ) {
		return;
	}
	tri->numVerts = (int)verts.size();
	tri->verts = (idDrawVert *)calloc( tri->numVerts + 1, sizeof( idDrawVert ) );
	for ( int i = 0; i < tri->numVerts; i++ ) {
		tri->verts[i] = verts[i];
	}
	tri->numIndexes = (int)indexes.size();
	tri->indexes = (glIndex_t *)calloc( tri->numIndexes + 1, sizeof( glIndex_t ) );
	for ( int i = 0; i < tri->numIndexes; i++ ) {
		tri->indexes[i] = indexes[i];
	}
	R_BoundTriSurf( tri );
	R_DeriveFacePlanes( tri );
	verts.clear();
	indexes.clear();
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) {
		printf( "usage: harness_decal <scenario.scn> <golden.txt>\n" );
		return 2;
	}
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	idMath::Init();

	FILE *in = fopen( argv[1], "rt" );
	if ( in == NULL ) {
		printf( "cannot open %s\n", argv[1] );
		return 2;
	}
	g_out = fopen( argv[2], "wt" );
	if ( g_out == NULL ) {
		printf( "cannot write %s\n", argv[2] );
		return 2;
	}

	static HViewDef viewDef;
	tr.viewDef = &viewDef;
	std::vector<HMaterial *> materials;
	HRenderModelStatic model;
	std::vector<idDrawVert> verts;
	std::vector<glIndex_t> indexes;
	idVec3 entityOrigin( 0, 0, 0 );
	int quarter = 0;
	bool force = false;
	idFixedWinding winding;
	idRenderModelDecal *decals = NULL;
	idRenderModelOverlay overlay;
	HEntityDef entityDef;
	memset( &entityDef, 0, sizeof( entityDef ) );

	char line[1024];
	while ( fgets( line, sizeof( line ), in ) != NULL ) {
		float a, b, c, d, e, f, g, h, k, l, m, n;
		int i1, i2, i3, i4, i5;
		char name[256];
		if ( line[0] == '#' || line[0] == '\n' || line[0] == '\r' || line[0] == 0 ) {
			continue;
		}
		if ( sscanf( line, "material %255s %d %d %d %f %f %f %f %f %f %f %f", name, &i1, &i2, &i3, &a, &b, &c, &d, &e, &f, &g, &h ) == 12 ) {
			HMaterial *mtr = new HMaterial;
			strcpy( mtr->name, name );
			mtr->allowOverlays = i1 != 0;
			mtr->decalInfo.stayTime = i2;
			mtr->decalInfo.fadeTime = i3;
			mtr->decalInfo.start[0] = a; mtr->decalInfo.start[1] = b; mtr->decalInfo.start[2] = c; mtr->decalInfo.start[3] = d;
			mtr->decalInfo.end[0] = e; mtr->decalInfo.end[1] = f; mtr->decalInfo.end[2] = g; mtr->decalInfo.end[3] = h;
			materials.push_back( mtr );
		} else if ( sscanf( line, "surface %255s", name ) == 1 ) {
			FinishSurface( verts, indexes, model );
			modelSurface_t &surf = model.surfaces.Alloc();
			surf.id = model.surfaces.Num() - 1;
			surf.shader = FindMaterial( materials, name );
			surf.geometry = R_AllocStaticTriSurf();
		} else if ( sscanf( line, "v %f %f %f", &a, &b, &c ) == 3 ) {
			idDrawVert v;
			v.Clear();
			v.xyz.Set( a, b, c );
			verts.push_back( v );
		} else if ( sscanf( line, "t %d %d %d", &i1, &i2, &i3 ) == 3 ) {
			indexes.push_back( i1 );
			indexes.push_back( i2 );
			indexes.push_back( i3 );
		} else if ( sscanf( line, "entity %f %f %f %d", &a, &b, &c, &i1 ) == 4 ) {
			entityOrigin.Set( a, b, c );
			quarter = i1;
		} else if ( sscanf( line, "force %d", &i1 ) == 1 ) {
			force = i1 != 0;
		} else if ( sscanf( line, "winding %f %f %f %f %f", &a, &b, &c, &d, &e ) == 5 ) {
			winding.AddPoint( idVec5( idVec3( a, b, c ), idVec2( d, e ) ) );
		} else if ( sscanf( line, "project %d %f %f %f %f %d %255s", &i1, &a, &b, &c, &d, &i2, name ) == 7 ) {
			FinishSurface( verts, indexes, model );
			decalProjectionInfo_t info, localInfo;
			idMat3 axis;
			axis.Identity();
			for ( int i = 0; i < quarter; i++ ) {
				idMat3 turn( 0, 1, 0, -1, 0, 0, 0, 0, 1 );
				axis = axis * turn;
			}
			if ( !idRenderModelDecal::CreateProjectionInfo( info, winding, idVec3( a, b, c ), i1 != 0, d, FindMaterial( materials, name ), i2 ) ) {
				fprintf( g_out, "PROJ FAIL\n" );
			} else {
				fprintf( g_out, "PROJ OK\n" );
				PrintInfo( "", info );
				idRenderModelDecal::GlobalProjectionInfoToLocal( localInfo, info, entityOrigin, axis );
				localInfo.force = force;
				PrintInfo( "L", localInfo );
				if ( decals == NULL ) {
					decals = idRenderModelDecal::Alloc();
				}
				decals->CreateDecal( &model, localInfo );
				PrintChain( decals );
			}
			winding.Clear();
		} else if ( sscanf( line, "draw %d", &i1 ) == 1 ) {
			viewDef.renderView.time = i1;
			viewEntity_t space;
			memset( &space, 0, sizeof( space ) );
			space.entityDef = &entityDef;
			g_drawSurfs.clear();
			for ( idRenderModelDecal *dec = decals; dec; dec = dec->Next() ) {
				dec->AddDecalDrawSurf( &space );
			}
			fprintf( g_out, "DRAW %d %d\n", i1, (int)g_drawSurfs.size() );
			for ( size_t s = 0; s < g_drawSurfs.size(); s++ ) {
				fprintf( g_out, "SURF %d %d %d\n", (int)s, g_drawSurfs[s]->numVerts, g_drawSurfs[s]->numIndexes );
				for ( int i = 0; i < g_drawSurfs[s]->numVerts; i++ ) {
					PrintVert( "DV", g_drawSurfs[s]->verts[i] );
				}
				fprintf( g_out, "DI" );
				for ( int i = 0; i < g_drawSurfs[s]->numIndexes; i++ ) {
					fprintf( g_out, " %d", g_drawSurfs[s]->indexes[i] );
				}
				fprintf( g_out, "\n" );
			}
		} else if ( sscanf( line, "remove %d", &i1 ) == 1 ) {
			decals = idRenderModelDecal::RemoveFadedDecals( decals, i1 );
			fprintf( g_out, "REMOVE %d\n", i1 );
			PrintChain( decals );
		} else if ( sscanf( line, "overlay %f %f %f %f %f %f %f %f %255s", &a, &b, &c, &d, &e, &f, &g, &h, name ) == 9 ) {
			FinishSurface( verts, indexes, model );
			idPlane axes[2];
			axes[0] = idPlane( a, b, c, d );
			axes[1] = idPlane( e, f, g, h );
			overlay.CreateOverlay( &model, axes, FindMaterial( materials, name ) );
			PrintOverlay( overlay );
		} else if ( sscanf( line, "pose %d %d %f %f %f", &i1, &i2, &a, &b, &c ) == 5 ) {
			FinishSurface( verts, indexes, model );
			srfTriangles_t *tri = model.surfaces[i1].geometry;
			tri->verts[i2].xyz.Set( a, b, c );
			R_BoundTriSurf( tri );
		} else if ( idStr::Cmpn( line, "addoverlay", 10 ) == 0 ) {
			FinishSurface( verts, indexes, model );
			overlay.AddOverlaySurfacesToModel( &model );
			fprintf( g_out, "ADDED %d %d\n", model.overlaysAdded, model.NumSurfaces() );
			for ( int s = 0; s < model.NumSurfaces(); s++ ) {
				const modelSurface_t *surf = model.Surface( s );
				if ( surf->id >= 0 ) {
					continue;
				}
				fprintf( g_out, "NSURF %d %s %d %d\n", surf->id, surf->shader->name, surf->geometry->numVerts,
					surf->geometry->numIndexes );
				PrintBounds( "NBOUNDS", surf->geometry->bounds );
				for ( int i = 0; i < surf->geometry->numVerts; i++ ) {
					PrintVert( "NV", surf->geometry->verts[i] );
				}
				fprintf( g_out, "NI" );
				for ( int i = 0; i < surf->geometry->numIndexes; i++ ) {
					fprintf( g_out, " %d", surf->geometry->indexes[i] );
				}
				fprintf( g_out, "\n" );
			}
		} else {
			printf( "bad line: %s", line );
			return 2;
		}
	}
	fclose( in );
	fclose( g_out );
	return 0;
}
