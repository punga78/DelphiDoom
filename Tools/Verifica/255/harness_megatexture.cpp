// Issue #255 (Doom 3, phase 8, ARB2 backend): driver of the parity check of the mega textures. Written for this repository
// (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108: idStr, idMath, idVec3, idDrawVert,
// idFile_Permanent) and with the REAL renderer code that Build-Harness-MegaTexture.ps1 cuts out of Reference\doom3\neo at
// build time and puts where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   Material.h        textureFilter_t, textureRepeat_t
//   Image.h           textureDepth_t
//   MegaTexture.h     the whole header (private: made public, so that the driver can print the members)
//   MegaTexture.cpp   from the cvars to the line before TargaHeader: RoundDownToPowerOfTwo, fillColor, colors,
//                     R_EmptyLevelImage (its _alloca of 1 MB made a malloc: the default stack is 1 MB),
//                     idMegaTexture::InitFromMegaFile, SetMappingForSurface, BindForViewOrigin, Unbind, SetViewOrigin,
//                     idTextureLevel::UpdateTile, UpdateForCenter, Invalidate
// MakeMegaTexture_f, GenerateMegaMipMaps and GenerateMegaPreview (the offline tool) are not cut. idCVar is the stub of
// precompiled.h, patched by the script to keep an integer value and the modified flag (made modified, as CVarSystem.cpp).
// GL and the images are stubs that write the lines of the Delphi fakes (TTestD3FakeMegaTextureGl,
// TTestD3FakeMegaTextureImages); ImageFromFunction generates at once (image_preload 1, the default).
//
// Usage: harness_megatexture.exe <scenario.scn> <out.txt> <work folder>
//   the grammar of the scenarios is in Tests\Source\DelphiDoom.Tests.D3Backend.MegaTextureScenario.pas; the files of the
//   scenario are written under <work folder>, which becomes the current folder.
#include "../idlib/precompiled.h"
#pragma hdrstop

#include <direct.h>
#include "../idlib/math/Simd_Generic.h"

idCVar *idCVar::list[64];
int idCVar::count;

// ------------------------------------------------------------------------------------------ the renderer types (real)

@@TYPES@@

// ------------------------------------------------------------------------------------------ fakes of the engine

static FILE *out = NULL;

#define GL_TEXTURE_2D			0x0DE1
#define GL_RGBA					0x1908
#define GL_UNSIGNED_BYTE		0x1401
#define GL_VERTEX_PROGRAM_ARB	0x8620

static unsigned int Fnv( const byte *data, int size ) {
	unsigned int h = 2166136261u;
	for ( int i = 0 ; i < size ; i++ ) {
		h ^= data[i];
		h *= 16777619u;
	}
	return h;
}

static unsigned int Bits( float f ) {
	unsigned int b;
	memcpy( &b, &f, 4 );
	return b;
}

class idImage {
public:
	idStr				name;
	void				Bind( void ) { fprintf( out, "bind %s\n", name.c_str() ); }
	void				GenerateImage( const byte *pic, int width, int height, textureFilter_t filter, bool allowDownSize,
							textureRepeat_t repeat, textureDepth_t depth ) {
		// the fill colour of the levels from 7 on is read past colors[8]: not part of the check
		int last = name.Last( '_' );
		int level = ( last >= 0 ) ? atoi( name.c_str() + last + 1 ) : 0;
		if ( level >= 7 ) {
			fprintf( out, "generate %s %d %d %d %d %d %d ub\n", name.c_str(), width, height, filter, allowDownSize ? 1 : 0, repeat, depth );
		} else {
			fprintf( out, "generate %s %d %d %d %d %d %d %08x\n", name.c_str(), width, height, filter, allowDownSize ? 1 : 0, repeat,
				depth, Fnv( pic, width * height * 4 ) );
		}
	}
};

class idImageManager {
public:
	idImageManager() {
		borderClampImage = Make( "_borderClamp" );
		whiteImage = Make( "_white" );
		blackImage = Make( "_black" );
	}
	// the naming of idImageManager::ImageFromFunction: ".tga" taken out, backslashes made slashes, case ignored
	idImage *			ImageFromFunction( const char *_name, void (*generatorFunction)( idImage *image ) ) {
		idStr name = _name;
		name.Replace( ".tga", "" );
		name.BackSlashesToSlashes();
		for ( int i = 0 ; i < levels.Num() ; i++ ) {
			if ( name.Icmp( levels[i]->name ) == 0 ) {
				return levels[i];
			}
		}
		idImage *image = Make( name );
		levels.Append( image );
		generatorFunction( image );
		return image;
	}
	void				BindNull( void ) { fprintf( out, "bindnull\n" ); }
	idImage *			borderClampImage;
	idImage *			whiteImage;
	idImage *			blackImage;
	idList<idImage *>	levels;
private:
	static idImage *	Make( const char *name ) { idImage *image = new idImage; image->name = name; return image; }
};

static idImageManager *globalImages = NULL;

static void GL_SelectTexture( int unit ) { fprintf( out, "select %d\n", unit ); }

static void qglProgramLocalParameter4fvARB( unsigned int target, unsigned int index, const float *p ) {
	fprintf( out, "vplocal %u %08x %08x %08x %08x\n", index, Bits( p[0] ), Bits( p[1] ), Bits( p[2] ), Bits( p[3] ) );
}

static void qglTexSubImage2D( unsigned int target, int level, int x, int y, int width, int height, unsigned int format,
	unsigned int type, const void *pixels ) {
	fprintf( out, "texsub %d %d %d %d %08x\n", level, x, y, width, Fnv( (const byte *)pixels, width * height * 4 ) );
}

class idCmdArgs;

// ------------------------------------------------------------------------------------------ the renderer code (real)

@@HEADER@@

@@CODE@@

// ------------------------------------------------------------------------------------------ the driver

static float ParseFloat( const char *text ) {
	if ( text[0] == '#' ) {
		unsigned int b = (unsigned int)strtoul( text + 1, NULL, 16 );
		float f;
		memcpy( &f, &b, 4 );
		return f;
	}
	return (float)atof( text );
}

static void MakeDirectories( const char *path ) {
	char buffer[1024];
	idStr::Copynz( buffer, path, sizeof( buffer ) );
	for ( char *p = buffer ; *p ; p++ ) {
		if ( *p == '/' || *p == '\\' ) {
			char c = *p;
			*p = 0;
			_mkdir( buffer );
			*p = c;
		}
	}
}

// the synthetic file of TTestD3FakeMegaTextureFiles.MakeFile
static void WriteMegaFile( const char *path, int tileSize, int wide, int high, int tiles, int seed ) {
	MakeDirectories( path );
	FILE *f = fopen( path, "wb" );
	if ( !f ) {
		fprintf( stderr, "cannot write %s\n", path );
		exit( 2 );
	}
	int size = ( tiles > 0 ) ? TILE_SIZE * TILE_SIZE * 4 * ( 1 + tiles ) : 12;
	byte *data = (byte *)calloc( size, 1 );
	int header[3] = { tileSize, wide, high };
	memcpy( data, header, 12 );
	for ( int p = TILE_SIZE * TILE_SIZE * 4 ; p < size ; p++ ) {
		data[p] = (byte)( ( (unsigned int)p * 2654435761u + (unsigned int)seed * 40503u ) >> 24 );
	}
	fwrite( data, 1, size, f );
	fclose( f );
	free( data );
}

static void WriteLevels( idMegaTexture *mega ) {
	for ( int i = 0 ; i < mega->numLevels ; i++ ) {
		idTextureLevel *l = &mega->levels[i];
		fprintf( out, "level %d %d %d %d %08x %08x %08x %08x\n", i, l->tileOffset, l->tilesWide, l->tilesHigh, Bits( l->parms[0] ),
			Bits( l->parms[1] ), Bits( l->parms[2] ), Bits( l->parms[3] ) );
	}
}

static idCVar *FindCVar( const char *name ) {
	for ( int i = 0 ; i < idCVar::count ; i++ ) {
		if ( strcmp( idCVar::list[i]->cvName, name ) == 0 ) {
			return idCVar::list[i];
		}
	}
	fprintf( stderr, "unknown cvar %s\n", name );
	exit( 2 );
	return NULL;
}

int main( int argc, char **argv ) {
	if ( argc < 4 ) {
		fprintf( stderr, "usage: harness_megatexture <scenario> <out> <work folder>\n" );
		return 2;
	}
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	Swap_Init();
	idStr::InitMemory();
	idLib::sys = sys;
	idLib::common = common;
	idLib::fileSystem = fileSystem;
	idMath::Init();

	FILE *scn = fopen( argv[1], "rb" );
	if ( !scn ) {
		fprintf( stderr, "no scenario %s\n", argv[1] );
		return 2;
	}
	out = fopen( argv[2], "wb" );
	if ( !out ) {
		fprintf( stderr, "cannot write %s\n", argv[2] );
		return 2;
	}
	_mkdir( argv[3] );
	if ( _chdir( argv[3] ) != 0 ) {
		fprintf( stderr, "no work folder %s\n", argv[3] );
		return 2;
	}
	globalImages = new idImageManager;

	idMegaTexture *mega = NULL;
	char line[8192];
	while ( fgets( line, sizeof( line ), scn ) ) {
		char *words[1024];
		int count = 0;
		for ( char *t = strtok( line, " \t\r\n" ) ; t && count < 1024 ; t = strtok( NULL, " \t\r\n" ) ) {
			words[count++] = t;
		}
		if ( count == 0 || words[0][0] == '#' ) {
			continue;
		}
		if ( strcmp( words[0], "file" ) == 0 ) {
			WriteMegaFile( words[1], atoi( words[2] ), atoi( words[3] ), atoi( words[4] ), atoi( words[5] ), atoi( words[6] ) );
		} else if ( strcmp( words[0], "init" ) == 0 ) {
			// the original leaks the file and the object of a failure: so does the driver
			mega = new idMegaTexture;
			if ( mega->InitFromMegaFile( words[1] ) ) {
				fprintf( out, "init %s ok %d\n", words[1], mega->numLevels );
				WriteLevels( mega );
			} else {
				fprintf( out, "init %s failed\n", words[1] );
				mega = NULL;
			}
		} else if ( strcmp( words[0], "cvar" ) == 0 ) {
			FindCVar( words[1] )->SetInteger( atoi( words[2] ) );
		} else if ( strcmp( words[0], "mapping" ) == 0 ) {
			int n = ( count - 1 ) / 5;
			idDrawVert *verts = new idDrawVert[n > 0 ? n : 1];
			for ( int i = 0 ; i < n ; i++ ) {
				memset( &verts[i], 0, sizeof( verts[i] ) );
				verts[i].xyz[0] = ParseFloat( words[1 + i * 5] );
				verts[i].xyz[1] = ParseFloat( words[2 + i * 5] );
				verts[i].xyz[2] = ParseFloat( words[3 + i * 5] );
				verts[i].st[0] = ParseFloat( words[4 + i * 5] );
				verts[i].st[1] = ParseFloat( words[5 + i * 5] );
			}
			// a new triangle every time: the Delphi side makes the mapping again at every call
			srfTriangles_t *tri = new srfTriangles_t;
			memset( tri, 0, sizeof( *tri ) );
			tri->numVerts = n;
			tri->verts = ( n > 0 ) ? verts : NULL;
			mega->SetMappingForSurface( tri );
			fprintf( out, "mapping %08x %08x %08x %08x %08x %08x %08x %08x\n",
				Bits( mega->localViewToTextureCenter[0][0] ), Bits( mega->localViewToTextureCenter[0][1] ),
				Bits( mega->localViewToTextureCenter[0][2] ), Bits( mega->localViewToTextureCenter[0][3] ),
				Bits( mega->localViewToTextureCenter[1][0] ), Bits( mega->localViewToTextureCenter[1][1] ),
				Bits( mega->localViewToTextureCenter[1][2] ), Bits( mega->localViewToTextureCenter[1][3] ) );
		} else if ( strcmp( words[0], "bind" ) == 0 ) {
			idVec3 origin( ParseFloat( words[1] ), ParseFloat( words[2] ), ParseFloat( words[3] ) );
			mega->BindForViewOrigin( origin );
			fprintf( out, "origin %08x %08x %08x\n", Bits( mega->currentViewOrigin[0] ), Bits( mega->currentViewOrigin[1] ),
				Bits( mega->currentViewOrigin[2] ) );
			WriteLevels( mega );
		} else if ( strcmp( words[0], "unbind" ) == 0 ) {
			mega->Unbind();
		} else {
			fprintf( stderr, "unknown command %s\n", words[0] );
			return 2;
		}
	}
	fclose( scn );
	fclose( out );
	return 0;
}
