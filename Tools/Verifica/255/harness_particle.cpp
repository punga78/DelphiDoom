// Issue #255 (Doom 3, phase 8: the particle systems): driver of the parity harness of idRenderModelPrt. Written for this repository
// (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with idMath::FtoiFast as rintf: the round to
// nearest of fistp) and with the REAL code that Build-Harness-Particle.ps1 cuts out of Reference\doom3\neo at build time and puts
// where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   framework\DeclTable.h, DeclTable.cpp, DeclParticle.h, DeclParticle.cpp      whole
//   renderer\Model_prt.cpp     parametricParticle_SnapshotName and idRenderModelPrt::InstantiateDynamicModel
// The declaration base, the declaration manager, the material, the static model, the triangle allocators and the cvars are fakes
// with the members the real code uses.
//
// Usage: harness_particle.exe <scenario.scn> <golden.txt>
//
// SCENARIO ('#' lines and empty lines are skipped outside a declaration):
//   decl table|particle <name>     a declaration: the lines up to 'end' are its text (after "<type> <name>"), parsed at 'end'
//   end
//   inst <name> <time> p0 .. p11 e0 .. e8 v0 .. v8
//                                  InstantiateDynamicModel of a model of the particle declaration at the view time (ms) with the
//                                  twelve shader parms, the entity axis and the view axis (rows); then every surface of the snapshot
// GOLDEN (floats as their bits, %08X):
//   decl <type> <name> ret=<0|1>                   then, for a particle, 'particle <name> stages=N bounds=...' and one 'stage' line
//   inst <name> <time> surfaces=<n>
//   surf <id> mat=<name> verts=<n> indexes=<n> bounds=<6 floats>
//    v <k> xyz=<3> st=<2> col=r,g,b,a
//    idx <the indexes>
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"

// the collision harness of 108 has an idMaterial, an idDeclManager, a reduced srfTriangles_t, modelSurface_t and idRenderModel of
// its own: the ones of this harness get other names
#define idMaterial HMaterial
#define idDeclManager HDeclManager
#define declManager hDeclManager
#define srfTriangles_s pSrfTriangles_s
#define srfTriangles_t pSrfTriangles_t
#define modelSurface_s pModelSurface_s
#define modelSurface_t pModelSurface_t
#define idRenderModel PRenderModel

static FILE *g_out;

// ------------------------------------------------------------------------------------------ declarations (fakes)

typedef enum {
	DECL_TABLE = 0, DECL_MATERIAL, DECL_SKIN, DECL_SOUND, DECL_ENTITYDEF, DECL_MODELDEF, DECL_FX, DECL_PARTICLE,
	DECL_AF, DECL_PDA, DECL_VIDEO, DECL_AUDIO, DECL_EMAIL, DECL_MODELEXPORT, DECL_MAPDEF
} declType_t;
const int DECL_LEXER_FLAGS	=	LEXFL_NOSTRINGCONCAT | LEXFL_NOSTRINGESCAPECHARS | LEXFL_ALLOWPATHNAMES |
								LEXFL_ALLOWMULTICHARLITERALS | LEXFL_ALLOWBACKSLASHSTRINGCONCAT | LEXFL_NOFATALERRORS;

class idDecl {
public:
	idDecl( void ) : recursion( 0 ) {}
	virtual ~idDecl( void ) {}
	const char *GetName( void ) const { return name.c_str(); }
	const char *GetFileName( void ) const { return "test.decl"; }
	int GetLineNum( void ) const { return 1; }
	void SetText( const char *t ) { text = t; }
	bool ReplaceSourceFileText( void ) { return true; }
	void MakeDefault( void ) {
		if ( ++recursion > 100 ) { recursion = 0; common->Error( "recursion" ); }
		FreeData();
		const char *d = DefaultDefinition();
		Parse( d, (int)strlen( d ) );
		--recursion;
	}
	virtual size_t Size( void ) const { return 0; }
	virtual const char *DefaultDefinition( void ) const { return "{ }"; }
	virtual bool Parse( const char *t, const int l ) { return true; }
	virtual void FreeData( void ) {}
	virtual void List( void ) const {}
	virtual void Print( void ) const {}
	idStr name, text;
	int recursion;
};

class HMaterial : public idDecl {};

#define MAX_DECLS 1024
static idDecl *g_decls[MAX_DECLS];
static int g_declTypes[MAX_DECLS];
static int g_numDecls;

static idDecl *LookupDecl( int type, const char *name ) {
	for ( int i = 0; i < g_numDecls; i++ ) {
		if ( g_declTypes[i] == type && idStr::Icmp( g_decls[i]->GetName(), name ) == 0 ) {
			return g_decls[i];
		}
	}
	return NULL;
}
static void AddDecl( int type, idDecl *decl ) {
	if ( g_numDecls >= MAX_DECLS ) { fprintf( stderr, "too many declarations\n" ); exit( 3 ); }
	g_declTypes[g_numDecls] = type;
	g_decls[g_numDecls++] = decl;
}

class HDeclManager {
public:
	void CreateNewDecl( declType_t, const char *, const char * ) {}
	const idDecl *FindType( declType_t type, const char *name, bool makeDefault = true ) {
		idDecl *d = LookupDecl( type, name );
		if ( d || !makeDefault ) {
			return d;
		}
		d = ( type == DECL_MATERIAL ) ? new HMaterial : new idDecl;
		d->name = name;
		AddDecl( type, d );
		return d;
	}
	const HMaterial *FindMaterial( const char *name, bool makeDefault = true ) {
		return static_cast<const HMaterial *>( FindType( DECL_MATERIAL, name, makeDefault ) );
	}
};
static HDeclManager theDeclManager;
HDeclManager *hDeclManager = &theDeclManager;

// renderEntity_t and renderView_t: the members the particles read
struct renderEntity_s { idMat3 axis; float shaderParms[12]; };
struct renderView_s { idMat3 viewaxis; int time; };
const int SHADERPARM_TIMEOFFSET			= 4;
const int SHADERPARM_DIVERSITY			= 5;
const int SHADERPARM_PARTICLE_STOPTIME	= 8;

// ------------------------------------------------------------------------------------------ the real declarations

@@TABLE_H@@

@@PARTICLE_H@@

@@TABLE_CPP@@

@@PARTICLE_CPP@@

// ------------------------------------------------------------------------------------------ the static model (fakes)

typedef int glIndex_t;
typedef struct srfTriangles_s {
	idBounds bounds;
	bool tangentsCalculated;
	bool facePlanesCalculated;
	int numVerts;
	idDrawVert *verts;
	int numIndexes;
	glIndex_t *indexes;
	idPlane *facePlanes;
} srfTriangles_t;

typedef struct modelSurface_s {
	int id;
	const HMaterial *shader;
	srfTriangles_t *geometry;
} modelSurface_t;

static srfTriangles_t *R_AllocStaticTriSurf( void ) { srfTriangles_t *t = new srfTriangles_t; memset( t, 0, sizeof( *t ) ); return t; }
static void R_AllocStaticTriSurfVerts( srfTriangles_t *tri, int numVerts ) { tri->verts = new idDrawVert[numVerts > 0 ? numVerts : 1]; }
static void R_AllocStaticTriSurfIndexes( srfTriangles_t *tri, int numIndexes ) { tri->indexes = new glIndex_t[numIndexes > 0 ? numIndexes : 1]; }
static void R_AllocStaticTriSurfPlanes( srfTriangles_t *tri, int numIndexes ) { tri->facePlanes = new idPlane[numIndexes > 0 ? numIndexes : 1]; }
static void R_FreeStaticTriSurfVertexCaches( srfTriangles_t * ) {}

class PRenderModel {
public:
	virtual ~PRenderModel( void ) {}
	virtual const char *Name( void ) const = 0;
};

class idRenderModelStatic : public PRenderModel {
public:
	idList<modelSurface_t> surfaces;
	idStr name;
	void InitEmpty( const char *n ) { name = n; }
	virtual const char *Name( void ) const { return name.c_str(); }
	bool FindSurfaceWithId( int id, int &surfaceNum ) const {
		for ( int i = 0; i < surfaces.Num(); i++ ) {
			if ( surfaces[i].id == id ) { surfaceNum = i; return true; }
		}
		return false;
	}
	bool DeleteSurfaceWithId( int id ) {
		for ( int i = 0; i < surfaces.Num(); i++ ) {
			if ( surfaces[i].id == id ) { surfaces.RemoveIndex( i ); return true; }
		}
		return false;
	}
};

struct viewDef_s { renderView_t renderView; };

idCVar r_useCachedDynamicModels( "r_useCachedDynamicModels", "1", CVAR_RENDERER | CVAR_BOOL, "" );
idCVar r_skipParticles( "r_skipParticles", "0", CVAR_RENDERER | CVAR_BOOL, "" );

class idRenderModelPrt {
public:
	idRenderModelPrt( void ) : particleSystem( NULL ) {}
	PRenderModel *InstantiateDynamicModel( const struct renderEntity_s *renderEntity, const struct viewDef_s *viewDef,
		PRenderModel *cachedModel );
	const idDeclParticle *particleSystem;
};

// ------------------------------------------------------------------------------------------ the real model of the particles

@@PRT_NAME@@

@@PRT_INSTANTIATE@@

// ------------------------------------------------------------------------------------------ driver

static void PrintFloat( float f ) { unsigned int u; memcpy( &u, &f, 4 ); fprintf( g_out, "%08X", u ); }
static void PrintFloats( const float *f, int n ) {
	for ( int i = 0; i < n; i++ ) { if ( i ) fputc( ',', g_out ); PrintFloat( f[i] ); }
}
static void PrintBounds( const idBounds &b ) { PrintFloats( b[0].ToFloatPtr(), 3 ); fputc( ',', g_out ); PrintFloats( b[1].ToFloatPtr(), 3 ); }

static char g_text[1 << 20];

static void ParseDecl( const char *type, const char *name ) {
	idDecl *d;
	int typeNum;
	if ( strcmp( type, "table" ) == 0 ) { d = new idDeclTable; typeNum = DECL_TABLE; }
	else if ( strcmp( type, "particle" ) == 0 ) { d = new idDeclParticle; typeNum = DECL_PARTICLE; }
	else { fprintf( stderr, "unknown type %s\n", type ); exit( 3 ); }
	d->name = name;
	AddDecl( typeNum, d );
	bool ret = d->Parse( g_text, (int)strlen( g_text ) );
	fprintf( g_out, "decl %s %s ret=%d\n", type, name, ret ? 1 : 0 );
	if ( typeNum == DECL_PARTICLE ) {
		idDeclParticle *p = static_cast<idDeclParticle *>( d );
		fprintf( g_out, "particle %s stages=%d depth=", name, p->stages.Num() );
		PrintFloat( p->depthHack );
		fprintf( g_out, " bounds=" );
		PrintBounds( p->bounds );
		fprintf( g_out, "\n" );
		for ( int i = 0; i < p->stages.Num(); i++ ) {
			fprintf( g_out, "stage %d mat=%s count=%d cycleMsec=%d bounds=", i,
				p->stages[i]->material ? p->stages[i]->material->GetName() : "(null)", p->stages[i]->totalParticles,
				p->stages[i]->cycleMsec );
			PrintBounds( p->stages[i]->bounds );
			fprintf( g_out, "\n" );
		}
	}
}

static void Instantiate( char **tok, int n ) {
	if ( n != 1 + 1 + 1 + 12 + 9 + 9 ) { fprintf( stderr, "bad inst line (%d words)\n", n ); exit( 3 ); }
	idDeclParticle *p = static_cast<idDeclParticle *>( LookupDecl( DECL_PARTICLE, tok[1] ) );
	if ( !p ) { fprintf( stderr, "no particle %s\n", tok[1] ); exit( 3 ); }
	renderEntity_s ent;
	memset( &ent, 0, sizeof( ent ) );
	viewDef_s view;
	memset( &view, 0, sizeof( view ) );
	view.renderView.time = atoi( tok[2] );
	for ( int i = 0; i < 12; i++ ) ent.shaderParms[i] = (float)atof( tok[3 + i] );
	float *ea = ent.axis.ToFloatPtr();
	for ( int i = 0; i < 9; i++ ) ea[i] = (float)atof( tok[15 + i] );
	float *va = view.renderView.viewaxis.ToFloatPtr();
	for ( int i = 0; i < 9; i++ ) va[i] = (float)atof( tok[24 + i] );

	idRenderModelPrt prt;
	prt.particleSystem = p;
	PRenderModel *m = prt.InstantiateDynamicModel( &ent, &view, NULL );
	idRenderModelStatic *s = static_cast<idRenderModelStatic *>( m );
	fprintf( g_out, "inst %s %d surfaces=%d\n", tok[1], view.renderView.time, s ? s->surfaces.Num() : -1 );
	if ( !s ) return;
	for ( int i = 0; i < s->surfaces.Num(); i++ ) {
		const modelSurface_t &surf = s->surfaces[i];
		const srfTriangles_t *tri = surf.geometry;
		fprintf( g_out, "surf %d mat=%s verts=%d indexes=%d bounds=", surf.id, surf.shader->GetName(), tri->numVerts, tri->numIndexes );
		PrintBounds( tri->bounds );
		fprintf( g_out, "\n" );
		for ( int k = 0; k < tri->numVerts; k++ ) {
			const idDrawVert &v = tri->verts[k];
			fprintf( g_out, " v %d xyz=", k );
			PrintFloats( v.xyz.ToFloatPtr(), 3 );
			fprintf( g_out, " st=" );
			PrintFloats( v.st.ToFloatPtr(), 2 );
			fprintf( g_out, " col=%d,%d,%d,%d\n", v.color[0], v.color[1], v.color[2], v.color[3] );
		}
		fprintf( g_out, " idx" );
		for ( int k = 0; k < tri->numIndexes; k++ ) fprintf( g_out, " %d", tri->indexes[k] );
		fprintf( g_out, "\n" );
	}
	delete m;
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) { fprintf( stderr, "usage: harness_particle <scenario> <golden>\n" ); return 2; }
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	idMath::Init();
	// the lexer wants these (as the driver of Tools\Verifica\108)
	Swap_Init();
	idStr::InitMemory();
	idLib::sys = sys;
	idLib::common = common;
	idLib::fileSystem = fileSystem;
	FILE *in = fopen( argv[1], "rb" );
	if ( !in ) { fprintf( stderr, "cannot read %s\n", argv[1] ); return 2; }
	g_out = fopen( argv[2], "wb" );
	if ( !g_out ) { fprintf( stderr, "cannot write %s\n", argv[2] ); return 2; }
	static char line[65536];
	char type[64], name[256];
	bool inDecl = false;
	while ( fgets( line, sizeof( line ), in ) ) {
		int len = (int)strlen( line );
		while ( len > 0 && ( line[len - 1] == '\n' || line[len - 1] == '\r' ) ) line[--len] = 0;
		if ( inDecl ) {
			if ( strcmp( line, "end" ) == 0 ) { ParseDecl( type, name ); inDecl = false; continue; }
			strcat( g_text, line );
			strcat( g_text, "\n" );
			continue;
		}
		if ( len == 0 || line[0] == '#' ) continue;
		char *tok[64];
		int n = 0;
		for ( char *t = strtok( line, " \t" ); t && n < 64; t = strtok( NULL, " \t" ) ) tok[n++] = t;
		if ( n == 0 ) continue;
		if ( strcmp( tok[0], "decl" ) == 0 && n == 3 ) {
			strcpy( type, tok[1] );
			strcpy( name, tok[2] );
			sprintf( g_text, "%s %s\n", type, name );
			inDecl = true;
		} else if ( strcmp( tok[0], "inst" ) == 0 ) {
			Instantiate( tok, n );
		} else {
			fprintf( stderr, "unknown command %s\n", tok[0] );
			return 3;
		}
	}
	fclose( in );
	fclose( g_out );
	return 0;
}
