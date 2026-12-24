// Issue #255 (Doom 3, phase 8, ARB2 backend, slice 9: the images of the files): driver of the parity check of the table of
// the images and of the loading of their files. Written for this repository (GPL v2 or later). It is linked with the REAL
// idlib (built as in Tools\Verifica\108: idStr, idLexer, idToken, idMath, idVec3) and with the REAL renderer code that
// Build-Harness-ImageFiles.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing
// of Doom 3 is stored in the repository):
//   Material.h        textureFilter_t, textureRepeat_t
//   Image.h           textureDepth_t, textureType_t, cubeFiles_t, MAX_IMAGE_NAME
//   Image_process.cpp the whole file (R_ResampleTexture, R_RotatePic, R_HorizontalFlip, R_VerticalFlip...)
//   Image_files.cpp   from the prototypes of LoadBMP on: LoadBMP, LoadPCX, LoadPCX32, LoadTGA, R_LoadImage,
//                     R_LoadCubeImages (LoadJPG is replaced by a stub that only asks the file: libjpeg is not built, and
//                     the packs of Doom 3 have no .jpg)
//   Image_program.cpp the whole file (R_LoadImageProgram, R_ParseImageProgram_r and the image operations)
//   Image_init.cpp    idImageManager::AllocImage, ImageFromFunction, ImageFromFile, GetImage
// idImage is a fake with the members those functions read and write; ShouldImageBePartialCached is false (image_useCache 0,
// the default) and image_preload is 0 (the images load when first bound, as the Delphi renderer does).
//
// Usage: harness_imagefiles.exe <folder>
//   <folder>\refs.txt        ref <filter> <allowDownSize> <repeat> <depth> <cube> <name>   (the ImageFromFile calls, in order)
//   <folder>\files\...       the files the Delphi side read (relative paths of the game)
// writes <folder>\imagefiles.cpp.txt:
//   ref <k> <index of the image>
//   image <index> <name> <filter> <repeat> <allowDownSize> <depth> <cube>, then
//     load <width> <height> <depth> <fnv>        a 2D image (R_LoadImageProgram)
//     cube <size> <fnv0> ... <fnv5>              a cube map (R_LoadCubeImages; "null" for a face it left NULL)
//     failed                                     nothing was loaded
#include "../idlib/precompiled.h"
#pragma hdrstop


#include <direct.h>
#include "../idlib/math/Simd_Generic.h"

static const ID_TIME_T FILE_NOT_FOUND_TIMESTAMP = 0xFFFFFFFF;

// ------------------------------------------------------------------------------------------ the renderer types (real)

@@TYPES@@

// ------------------------------------------------------------------------------------------ fakes of the engine

struct HCvar { int v; bool GetBool( void ) const { return v != 0; } int GetInteger( void ) const { return v; } };

void *R_StaticAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
void *R_ClearedStaticAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
void R_StaticFree( void *data ) { free( data ); }

class idImage {
public:
	idImage() : hashNext( NULL ), generatorFunction( NULL ), cubeFiles( CF_2D ), filter( TF_DEFAULT ), repeat( TR_REPEAT ),
		allowDownSize( false ), depth( TD_DEFAULT ), type( TT_DISABLED ), levelLoadReferenced( false ), partialImage( NULL ),
		referencedOutsideLevelLoad( false ), precompressedFile( false ), isPartialImage( false ), uploadWidth( 0 ),
		uploadHeight( 0 ) {}
	bool				ShouldImageBePartialCached( void ) { return false; }
	void				ActuallyLoadImage( bool, bool ) {}
	idStr				imgName;
	idImage *			hashNext;
	void				( *generatorFunction )( idImage *image );
	cubeFiles_t			cubeFiles;
	textureFilter_t		filter;
	textureRepeat_t		repeat;
	bool				allowDownSize;
	textureDepth_t		depth;
	textureType_t		type;
	bool				levelLoadReferenced;
	idImage *			partialImage;
	bool				referencedOutsideLevelLoad;
	bool				precompressedFile;
	bool				isPartialImage;
	int					uploadWidth, uploadHeight;
};

class idImageManager {
public:
	idImageManager() : insideLevelLoad( false ), defaultImage( NULL ) {
		memset( imageHashTable, 0, sizeof( imageHashTable ) );
		image_preload.v = 0;
		image_roundDown.v = 1;
	}
	idImage *			ImageFromFile( const char *name, textureFilter_t filter, bool allowDownSize,
							textureRepeat_t repeat, textureDepth_t depth, cubeFiles_t cubeMap = CF_2D );
	idImage *			ImageFromFunction( const char *name, void (*generatorFunction)( idImage *image ) );
	idImage *			GetImage( const char *name ) const;
	idImage *			AllocImage( const char *name );
	idList<idImage*>	images;
	idImage *			imageHashTable[FILE_HASH_SIZE];
	bool				insideLevelLoad;
	idImage *			defaultImage;
	HCvar				image_preload;
	HCvar				image_roundDown;
};

static idImageManager imageManager;
static idImageManager *globalImages = &imageManager;

struct HDeclManager { void MediaPrint( const char *, ... ) {} };
static HDeclManager harnessDeclManager;
#define declManager ( &harnessDeclManager )

// ------------------------------------------------------------------------------------------ the renderer code (real)

void R_LoadImageProgram( const char *name, byte **pic, int *width, int *height, ID_TIME_T *timestamps, textureDepth_t *depth = NULL );

@@PROCESS@@

@@FILES@@

@@PROGRAM@@

@@INIT@@

#undef declManager

// ------------------------------------------------------------------------------------------ the driver

static unsigned int Fnv( const byte *data, int size ) {
	unsigned int h = 2166136261u;
	for ( int i = 0 ; i < size ; i++ ) {
		h ^= data[i];
		h *= 16777619u;
	}
	return h;
}

// the generators of idImageManager::Init: their pixels are not part of this check (Build-Harness-Images.ps1 has them)
static void HGenerator( idImage *image ) {}
static void HCubeGenerator( idImage *image ) {}

int main( int argc, char **argv ) {
	if ( argc < 2 ) {
		fprintf( stderr, "usage: harness_imagefiles <folder>\n" );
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
	char path[1024];
	idStr::snPrintf( path, sizeof( path ), "%s\\refs.txt", argv[1] );
	FILE *refs = fopen( path, "rb" );
	if ( !refs ) {
		fprintf( stderr, "no refs.txt in %s\n", argv[1] );
		return 2;
	}
	idStr::snPrintf( path, sizeof( path ), "%s\\imagefiles.cpp.txt", argv[1] );
	FILE *out = fopen( path, "wb" );
	idStr::snPrintf( path, sizeof( path ), "%s\\files", argv[1] );
	if ( _chdir( path ) != 0 ) {
		fprintf( stderr, "no files folder\n" );
		return 2;
	}
	idStr::snPrintf( path, sizeof( path ), "%s\\pixels", argv[1] );
	_mkdir( path );

	// idImageManager::Init, in its order
	static const char *builtIn[] = { "_default", "_white", "_black", "_borderClamp", "_flat", "_ambient", "_specularTable",
		"_specular2DTable", "_ramp", "_alphaRamp", "_alphaNotch", "_fog", "_fogEnter", "_normalCubeMap", "_noFalloff",
		"_quadratic", "_cinematic", "_scratch", "_scratch2", "_accum", "_scratchCubeMap", "_currentRender" };
	for ( int i = 0 ; i < (int)( sizeof( builtIn ) / sizeof( builtIn[0] ) ) ; i++ ) {
		idImage *image = imageManager.ImageFromFunction( builtIn[i], HGenerator );
		if ( i == 0 ) {
			imageManager.defaultImage = image;
		}
	}

	char line[4096];
	int k = 0;
	while ( fgets( line, sizeof( line ), refs ) ) {
		int filter, allow, repeat, depth, cube, used;
		char *end = line + strlen( line );
		while ( end > line && ( end[-1] == '\n' || end[-1] == '\r' ) ) {
			*--end = 0;
		}
		if ( sscanf( line, "ref %d %d %d %d %d %n", &filter, &allow, &repeat, &depth, &cube, &used ) < 5 ) {
			continue;
		}
		idImage *image = imageManager.ImageFromFile( line + used, (textureFilter_t)filter, allow != 0, (textureRepeat_t)repeat,
			(textureDepth_t)depth, (cubeFiles_t)cube );
		fprintf( out, "ref %d %d\n", k, imageManager.images.FindIndex( image ) );
		k++;
	}
	fclose( refs );

	for ( int i = 0 ; i < imageManager.images.Num() ; i++ ) {
		idImage *image = imageManager.images[i];
		if ( image->generatorFunction ) {
			continue;
		}
		fprintf( out, "image %d %s %d %d %d %d %d\n", i, image->imgName.c_str(), image->filter, image->repeat,
			image->allowDownSize ? 1 : 0, image->depth, image->cubeFiles );
		if ( image->cubeFiles != CF_2D ) {
			byte *pics[6];
			int size = 0;
			ID_TIME_T timestamp;
			R_LoadCubeImages( image->imgName, image->cubeFiles, pics, &size, &timestamp );
			if ( pics[0] == NULL ) {
				fprintf( out, "failed\n" );
				continue;
			}
			fprintf( out, "cube %d", size );
			for ( int f = 0 ; f < 6 ; f++ ) {
				if ( pics[f] ) {
					fprintf( out, " %08x", Fnv( pics[f], size * size * 4 ) );
					R_StaticFree( pics[f] );
				} else {
					fprintf( out, " null" );
				}
			}
			fprintf( out, "\n" );
		} else {
			byte *pic = NULL;
			int width = 0, height = 0;
			ID_TIME_T timestamp;
			textureDepth_t depth = image->depth;
			R_LoadImageProgram( image->imgName, &pic, &width, &height, &timestamp, &depth );
			if ( pic == NULL ) {
				fprintf( out, "failed\n" );
				continue;
			}
			fprintf( out, "load %d %d %d %08x\n", width, height, depth, Fnv( pic, width * height * 4 ) );
			// the pixels of the normal maps made by addnormals, for the measure of the Delphi test (x87 in the sums)
			if ( idStr::Icmpn( image->imgName, "addnormals", 10 ) == 0 ) {
				idStr::snPrintf( path, sizeof( path ), "%s\\pixels\\%d.cpp.raw", argv[1], i );
				FILE *raw = fopen( path, "wb" );
				if ( raw ) {
					fwrite( pic, 1, width * height * 4, raw );
					fclose( raw );
				}
			}
			R_StaticFree( pic );
		}
	}
	fclose( out );
	return 0;
}
