// Issue #255 (Doom 3, phase 8, ARB2 backend, slice 4): driver of the parity harness of the uploads of the images.
// Written for this repository (GPL v2 or later). Build-Harness-Images.ps1 cuts the REAL code out of Reference\doom3\neo at
// build time and puts it where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   Material.h          textureFilter_t, textureRepeat_t
//   Image.h             textureDepth_t, textureType_t
//   tr_local.h          tmu_t, MAX_MULTITEXTURE_UNITS, glstate_t, FALLOFF_TEXTURE_SIZE, FOG_ENTER_SIZE
//   tr_backend.cpp      GL_SelectTexture
//   Image_load.cpp      mipBlendColors, MakePowerOfTwo, idImage::SelectInternalFormat, SetImageFilterAndRepeat, GetDownsize,
//                       GenerateImage, GenerateCubeImage, PurgeImage, Bind
//   Image_init.cpp      the generator functions from R_RampImage to R_QuadraticImage (idImage::MakeDefault among them)
//   Image_process.cpp   R_SetBorderTexels, R_MipMap, R_BlendOverTexture
//   RenderSystem_init.cpp  GL_CheckErrors
//   idlib\math          the lookup table and idMath::Init, InvSqrt, Sqrt, Fabs
// No idlib: idImage is a small class of this driver with the members the cut code reads; ActuallyLoadImage is only its
// generator branch (the files, the precompressed images and the partial images are not ported). The qgl* functions are stubs
// that write the line of TGlCallEncoder (the pixels of glTexImage2D and the names of glDeleteTextures as h:<FNV-1a>/<size>);
// glGetError answers from the queue of the scenario, else 0; glGenTextures gives 1, 2, 3...
//
// Usage: harness_images.exe <scenario.scn> <golden.txt>
//
// SCENARIO ('#' lines and empty lines are skipped; numbers in decimal or 0x hexadecimal):
//   config key=value ...   glConfig: initialized, maxsize, compression, palette, aniso, lodbias, cubemap, units, imageunits
//   cvar <name> <value>    usecompression, normalcompression, allformats, downsize, downsizelimit, downsizespecular,
//                          downsizespecularlimit, downsizebump, downsizebumplimit, forcedownsize, colormips, minfilter,
//                          maxfilter, anisotropy (float), lodbias (float), ignoreerrors, developer
//   answer error <n>       queues the answer of the next glGetError
//   image <id> <name>      a new image (id 0..63) with the generator of the built in name, or none for another name
//   generate <id> <w> <h> <filter> <allowdown> <repeat> <depth> <pattern> <seed>   idImage::GenerateImage
//   cube <id> <size> <filter> <allowdown> <depth> <pattern> <seed>                 idImage::GenerateCubeImage
//   default <id>           idImage::MakeDefault
//   bind <id>              idImage::Bind
//   purge <id>             idImage::PurgeImage
//   tmu <unit>             GL_SelectTexture
//   copy <id> <x> <y> <w> <h> <oversized>   idImage::CopyFramebuffer (slice 8; cvar lowresfx is g_lowresFullscreenFX)
//   scratch <id> <cols> <rows> <pattern> <seed>                                     idImage::UploadScratch (slice 8)
//   dump <id>              IMAGE <id> texnum=<n> type=<n> format=<n> mono=<0|1> upload=<w>x<h> defaulted=<0|1>
//                          filter=<n> repeat=<n> depth=<n>
//   The enums are numbers in the order of the C++ (filter 0 linear 1 nearest 2 default; repeat 0 repeat 1 clamp 2 border
//   3 zero 4 zero alpha; depth 0 specular 1 diffuse 2 default 3 bump 4 high quality). The pixels of a pattern come from
//   s = s * 1103515245 + 12345, byte (s >> 16) & 255, starting from the seed: random (four bytes), opaque (three, alpha 255),
//   zeroalpha (three, alpha 0), gray (one for r, g, b, alpha 255), grayalpha (one for r, g, b, one for alpha), intensity
//   (one for all four), mono (r, then g = r xor (byte and 7), b = r xor (byte and 15), alpha 255), flat (128 128 128 255).
//   A cube gives each face its own pixels, one after the other with the same generator.
// GOLDEN: for every command "> " and the command as written, then the GL calls it made, PRINTF <text> for common->Printf
// (without the line feed), WARNING <text> for common->Warning, ERROR <text> for common->Error and common->FatalError (they
// throw: the rest of the call is not run).

#include <windows.h>
#include <gl/gl.h>
#include "glext.h"
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include <math.h>
#include <assert.h>
#include <string>
#include <deque>

typedef unsigned char byte;
typedef unsigned long dword;
#define ID_INLINE inline

static FILE *out = NULL;

static void Line( const char *fmt, ... ) {
	va_list args;
	va_start( args, fmt );
	vfprintf( out, fmt, args );
	va_end( args );
	fputc( '\n', out );
}

static unsigned FloatBits( float value ) {
	unsigned bits;
	memcpy( &bits, &value, sizeof( bits ) );
	return bits;
}

// ---------------------------------------------------------------------------------------------------------------------------
// the encoder of the recorder (TGlFnv, TGlCallEncoder.FormatBlock and FormatImage for GL_RGBA / GL_UNSIGNED_BYTE)

static const unsigned long long FNV_OFFSET = 0xCBF29CE484222325ULL;
static const unsigned long long FNV_PRIME = 0x00000100000001B3ULL;

static unsigned long long Fnv( unsigned long long hash, const void *data, size_t size ) {
	const byte *p = (const byte *)data;
	for ( size_t i = 0; i < size; i++ ) {
		hash = ( hash ^ p[i] ) * FNV_PRIME;
	}
	return hash;
}

static std::string Block( const void *data, long long size ) {
	char text[64];
	if ( data == NULL ) {
		return "nil";
	}
	if ( size <= 0 || size > 268435456 ) {
		return "ptr";
	}
	sprintf( text, "h:%016llx/%lld", Fnv( FNV_OFFSET, data, (size_t)size ), size );
	return text;
}

static std::deque<unsigned> errorAnswers;
static GLuint lastTexture = 0;

static void qglEnable( GLenum cap ) { Line( "glEnable($%04X)", cap ); }
static void qglDisable( GLenum cap ) { Line( "glDisable($%04X)", cap ); }
static void qglBindTexture( GLenum target, GLuint texture ) { Line( "glBindTexture($%04X,%u)", target, texture ); }
static void qglActiveTextureARB( GLenum texture ) { Line( "glActiveTextureARB($%04X)", texture ); }
static void qglClientActiveTextureARB( GLenum texture ) { Line( "glClientActiveTextureARB($%04X)", texture ); }
static void qglGenTextures( GLsizei n, GLuint *textures ) {
	Line( "glGenTextures(%d,ptr)", n );
	for ( int i = 0; i < n; i++ ) {
		textures[i] = ++lastTexture;
	}
}
static void qglDeleteTextures( GLsizei n, const GLuint *textures ) {
	Line( "glDeleteTextures(%d,%s)", n, Block( textures, (long long)n * 4 ).c_str() );
}
static void qglTexImage2D( GLenum target, GLint level, GLint internalformat, GLsizei width, GLsizei height, GLint border,
	GLenum format, GLenum type, const GLvoid *pixels ) {
	// GL_RGBA and GL_UNSIGNED_BYTE: rows of width * 4 bytes, already aligned to 4
	Line( "glTexImage2D($%04X,%d,%d,%d,%d,%d,$%04X,$%04X,%s)", target, level, internalformat, width, height, border, format,
		type, Block( pixels, (long long)width * height * 4 ).c_str() );
}
static void qglTexParameterf( GLenum target, GLenum pname, GLfloat param ) {
	Line( "glTexParameterf($%04X,$%04X,#%08X)", target, pname, FloatBits( param ) );
}
static void qglTexParameteri( GLenum target, GLenum pname, GLint param ) {
	Line( "glTexParameteri($%04X,$%04X,%d)", target, pname, param );
}
static void qglTexParameterfv( GLenum target, GLenum pname, const GLfloat *params ) {
	Line( "glTexParameterfv($%04X,$%04X,%s)", target, pname, params != NULL ? "ptr" : "nil" );
}
static void qglPrioritizeTextures( GLsizei n, const GLuint *textures, const GLclampf *priorities ) {
	Line( "glPrioritizeTextures(%d,ptr,ptr)", n );
}
// slice 8: CopyFramebuffer and UploadScratch
static void qglReadBuffer( GLenum mode ) { Line( "glReadBuffer($%04X)", mode ); }
static void qglCopyTexImage2D( GLenum target, GLint level, GLenum internalFormat, GLint x, GLint y, GLsizei width,
	GLsizei height, GLint border ) {
	Line( "glCopyTexImage2D($%04X,%d,$%04X,%d,%d,%d,%d,%d)", target, level, internalFormat, x, y, width, height, border );
}
static void qglCopyTexSubImage2D( GLenum target, GLint level, GLint xoffset, GLint yoffset, GLint x, GLint y, GLsizei width,
	GLsizei height ) {
	Line( "glCopyTexSubImage2D($%04X,%d,%d,%d,%d,%d,%d,%d)", target, level, xoffset, yoffset, x, y, width, height );
}
static void qglTexSubImage2D( GLenum target, GLint level, GLint xoffset, GLint yoffset, GLsizei width, GLsizei height,
	GLenum format, GLenum type, const GLvoid *pixels ) {
	Line( "glTexSubImage2D($%04X,%d,%d,%d,%d,%d,$%04X,$%04X,%s)", target, level, xoffset, yoffset, width, height, format, type,
		Block( pixels, (long long)width * height * 4 ).c_str() );
}

static GLenum qglGetError( void ) {
	Line( "glGetError()" );
	if ( errorAnswers.empty() ) {
		return GL_NO_ERROR;
	}
	unsigned error = errorAnswers.front();
	errorAnswers.pop_front();
	return error;
}

// ---------------------------------------------------------------------------------------------------------------------------
// the engine around the cut code

struct harnessError_t { int dummy; };

static void Throw( const char *kind, const char *fmt, va_list args ) {
	char text[1024];
	vsnprintf( text, sizeof( text ), fmt, args );
	Line( "%s %s", kind, text );
	harnessError_t error = { 0 };
	throw error;
}

struct fakeCommon_t {
	void Printf( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		size_t length = strlen( text );
		while ( length > 0 && text[length - 1] == '\n' ) {
			text[--length] = 0;
		}
		Line( "PRINTF %s", text );
	}
	void Warning( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		Line( "WARNING %s", text );
	}
	void Error( const char *fmt, ... ) {
		va_list args;
		va_start( args, fmt );
		Throw( "ERROR", fmt, args );
		va_end( args );
	}
	void FatalError( const char *fmt, ... ) {
		va_list args;
		va_start( args, fmt );
		Throw( "ERROR", fmt, args );
		va_end( args );
	}
};
static fakeCommon_t commonObject;
static fakeCommon_t *common = &commonObject;

struct fakeCVar_t {
	float value;
	bool GetBool( void ) const { return value != 0; }
	int GetInteger( void ) const { return (int)value; }
	float GetFloat( void ) const { return value; }
};

class idStr {
public:
	idStr( void ) { text[0] = 0; }
	idStr( const char *value ) { strncpy( text, value, sizeof( text ) - 1 ); text[sizeof( text ) - 1] = 0; }
	const char *c_str( void ) const { return text; }
	operator const char *( void ) const { return text; }
	static int snPrintf( char *dest, int size, const char *fmt, ... ) {
		va_list args;
		va_start( args, fmt );
		int length = vsnprintf( dest, size, fmt, args );
		va_end( args );
		return length;
	}
private:
	char text[256];
};

#define R_StaticAlloc( size ) malloc( size )
#define R_StaticFree( p ) free( p )
#define Mem_Alloc( size ) malloc( size )
#define Mem_Free( p ) free( p )
#define MAX_IMAGE_NAME 256

static void R_WriteTGA( const char *filename, const byte *data, int width, int height, bool flipVertical = false ) {
	Line( "R_WriteTGA %s", filename );
}

class idMath {
public:
	static void Init( void );
	static float InvSqrt( float x );
	static float Sqrt( float x );
	static float Fabs( float f );
private:
@@MATH_PRIVATE@@
};

@@MATH_FUNCTIONS@@

@@MATERIAL_TYPES@@

@@IMAGE_TYPES@@

@@TRLOCAL_TYPES@@

struct fakeGlConfig_t {
	bool isInitialized;
	int maxTextureSize;
	int maxTextureUnits, maxTextureImageUnits;
	bool textureCompressionAvailable, sharedTexturePaletteAvailable, anisotropicAvailable, textureLODBiasAvailable;
	bool cubeMapAvailable;
};
static fakeGlConfig_t glConfig = { true, 2048, 8, 16, true, false, true, true, true };

struct fakeBackEnd_t {
	glstate_t glState;
	int frameCount;
	int c_copyFrameBuffer;
};

// cvarSystem->GetCVarBool( "g_lowresFullscreenFX" ) of CopyFramebuffer (a cvar of the game)
struct fakeCVarSystem_t {
	bool lowresFullscreenFX;
	bool GetCVarBool( const char *name ) const {
		if ( strcmp( name, "g_lowresFullscreenFX" ) ) {
			fprintf( stderr, "unknown cvar: %s\n", name );
			exit( 3 );
		}
		return lowresFullscreenFX;
	}
};
static fakeCVarSystem_t cvarSystemObject = { false };
static fakeCVarSystem_t *cvarSystem = &cvarSystemObject;
static fakeBackEnd_t backEnd;

struct fakeTr_t {
	float ambientLightVector[4];
	void *logFile;
};
static fakeTr_t tr = { { 0.5f, 0.5f - 0.385f, 0.8925f, 1.0f }, NULL };

static fakeCVar_t com_purgeAll = { 0 };
static fakeCVar_t com_developer = { 0 };
static fakeCVar_t r_ignoreGLErrors = { 1 };

static void RB_LogComment( const char *comment, ... ) {
	// tr.logFile is NULL unless r_logFile is set: the original writes nothing
}

class idImage {
public:
	idImage( void );
	void Bind( void );
	void PurgeImage( void );
	void GenerateImage( const byte *pic, int width, int height, textureFilter_t filter, bool allowDownSize,
		textureRepeat_t repeat, textureDepth_t depth );
	void GenerateCubeImage( const byte *pic[6], int size, textureFilter_t filter, bool allowDownSize, textureDepth_t depth );
	void MakeDefault( void );
	void CopyFramebuffer( int x, int y, int width, int height, bool useOversizedBuffer );
	void UploadScratch( const byte *pic, int width, int height );
	void SetImageFilterAndRepeat( void ) const;
	void GetDownsize( int &scaled_width, int &scaled_height ) const;
	GLenum SelectInternalFormat( const byte **dataPtrs, int numDataPtrs, int width, int height, textureDepth_t minimumDepth,
		bool *monochromeResult ) const;
	void UploadCompressedNormalMap( int width, int height, const byte *rgba, int mipLevel );
	void ImageProgramStringToCompressedFileName( const char *imageProg, char *fileName ) const;
	void ActuallyLoadImage( bool checkForPrecompressed, bool fromBackEnd );
	void StartBackgroundImageLoad( void ) {}

	static const int TEXTURE_NOT_LOADED = -1;

	idStr imgName;
	void ( *generatorFunction )( idImage *image );
	GLuint texnum;
	textureType_t type;
	textureFilter_t filter;
	textureRepeat_t repeat;
	textureDepth_t depth;
	bool allowDownSize;
	int internalFormat;
	bool isMonochrome;
	bool defaulted;
	int uploadWidth, uploadHeight, uploadDepth;
	int frameUsed, bindCount;
	idImage *partialImage;
	idImage *cacheUsageNext, *cacheUsagePrev;
	bool backgroundLoadInProgress;
};

idImage::idImage( void ) {
	// the members that the constructor of Image_init.cpp sets
	generatorFunction = NULL;
	texnum = TEXTURE_NOT_LOADED;
	type = TT_DISABLED;
	filter = TF_DEFAULT;
	repeat = TR_REPEAT;
	depth = TD_DEFAULT;
	allowDownSize = false;
	internalFormat = 0;
	isMonochrome = false;
	defaulted = false;
	uploadWidth = uploadHeight = uploadDepth = 0;
	frameUsed = bindCount = 0;
	partialImage = NULL;
	cacheUsageNext = cacheUsagePrev = NULL;
	backgroundLoadInProgress = false;
}

void idImage::UploadCompressedNormalMap( int width, int height, const byte *rgba, int mipLevel ) {
	// the 8 bit normal maps of the NV paths are not ported: an error on both sides
	common->Error( "GenerateImage: the 8 bit palette of the normal maps (GL_COLOR_INDEX8_EXT) is not supported" );
}

void idImage::ImageProgramStringToCompressedFileName( const char *imageProg, char *fileName ) const {
	strcpy( fileName, imageProg );
}

void idImage::ActuallyLoadImage( bool checkForPrecompressed, bool fromBackEnd ) {
	// this is the ONLY place generatorFunction will ever be called (the branch of the generator of Image_load.cpp)
	if ( generatorFunction ) {
		generatorFunction( this );
		return;
	}
	common->Error( "idImage::Bind: the image %s has no texture and no generator", imgName.c_str() );
}

struct fakeImageManager_t {
	fakeCVar_t image_useCompression, image_useNormalCompression, image_useAllFormats;
	fakeCVar_t image_downSize, image_downSizeLimit, image_downSizeSpecular, image_downSizeSpecularLimit;
	fakeCVar_t image_downSizeBump, image_downSizeBumpLimit, image_forceDownSize, image_colorMipLevels;
	fakeCVar_t image_writeNormalTGA, image_writeTGA, image_writeNormalTGAPalletized;
	int textureMinFilter, textureMaxFilter;
	float textureAnisotropy, textureLODBias;
	idImage cacheLRU;
	byte originalToCompressed[256];
	byte compressedPalette[768];
};
static fakeImageManager_t imageManagerObject = {
	{ 1 }, { 2 }, { 1 }, { 0 }, { 256 }, { 0 }, { 64 }, { 0 }, { 128 }, { 0 }, { 0 }, { 0 }, { 0 }, { 0 },
	GL_LINEAR_MIPMAP_LINEAR, GL_LINEAR, 1.0f, 0.0f
};
static fakeImageManager_t *globalImages = &imageManagerObject;

void GL_CheckErrors( void );
byte *R_MipMap( const byte *in, int width, int height, bool preserveBorder );
void R_SetBorderTexels( byte *inBase, int width, int height, const byte border[4] );
void R_BlendOverTexture( byte *data, int pixelCount, const byte blend[4] );

@@BACKEND@@

@@PROCESS@@

@@CHECK_ERRORS@@

@@IMAGE_LOAD@@

@@IMAGE_INIT@@

// ---------------------------------------------------------------------------------------------------------------------------
// the scenario

static idImage *images[64];

struct generatorName_t {
	const char *name;
	void ( *function )( idImage *image );
};

// idImageManager::Init (with _rgba8 and _rgb8 for the two generators that Init gives only to other names)
static const generatorName_t generators[] = {
	{ "_default", R_DefaultImage }, { "_white", R_WhiteImage }, { "_black", R_BlackImage },
	{ "_borderClamp", R_BorderClampImage }, { "_flat", R_FlatNormalImage }, { "_ambient", R_AmbientNormalImage },
	{ "_specularTable", R_SpecularTableImage }, { "_specular2DTable", R_Specular2DTableImage }, { "_ramp", R_RampImage },
	{ "_alphaRamp", R_RampImage }, { "_alphaNotch", R_AlphaNotchImage }, { "_fog", R_FogImage },
	{ "_fogEnter", R_FogEnterImage }, { "_normalCubeMap", makeNormalizeVectorCubeMap },
	{ "_noFalloff", R_CreateNoFalloffImage }, { "_quadratic", R_QuadraticImage }, { "_rgba8", R_RGBA8Image },
	{ "_rgb8", R_RGB8Image }, { "_cinematic", R_RGBA8Image }, { "_scratch", R_RGBA8Image },
	{ "_scratch2", R_RGBA8Image }, { "_accum", R_RGBA8Image }, { "_scratchCubeMap", makeNormalizeVectorCubeMap },
	{ "_currentRender", R_RGBA8Image }, { NULL, NULL }
};

static unsigned seedState;

static int NextByte( void ) {
	seedState = seedState * 1103515245u + 12345u;
	return ( seedState >> 16 ) & 255;
}

static void FillPattern( byte *pixels, int count, const char *pattern ) {
	for ( int i = 0; i < count; i++ ) {
		byte *p = pixels + i * 4;
		if ( !strcmp( pattern, "random" ) ) {
			p[0] = NextByte(); p[1] = NextByte(); p[2] = NextByte(); p[3] = NextByte();
		} else if ( !strcmp( pattern, "opaque" ) ) {
			p[0] = NextByte(); p[1] = NextByte(); p[2] = NextByte(); p[3] = 255;
		} else if ( !strcmp( pattern, "zeroalpha" ) ) {
			p[0] = NextByte(); p[1] = NextByte(); p[2] = NextByte(); p[3] = 0;
		} else if ( !strcmp( pattern, "gray" ) ) {
			p[0] = p[1] = p[2] = NextByte(); p[3] = 255;
		} else if ( !strcmp( pattern, "grayalpha" ) ) {
			p[0] = p[1] = p[2] = NextByte(); p[3] = NextByte();
		} else if ( !strcmp( pattern, "intensity" ) ) {
			p[0] = p[1] = p[2] = p[3] = NextByte();
		} else if ( !strcmp( pattern, "mono" ) ) {
			p[0] = NextByte(); p[1] = p[0] ^ ( NextByte() & 7 ); p[2] = p[0] ^ ( NextByte() & 15 ); p[3] = 255;
		} else if ( !strcmp( pattern, "flat" ) ) {
			p[0] = 128; p[1] = 128; p[2] = 128; p[3] = 255;
		} else {
			fprintf( stderr, "unknown pattern: %s\n", pattern );
			exit( 3 );
		}
	}
}

static const char *Value( const char *text, const char *key ) {
	size_t keyLength = strlen( key );
	const char *p = text;
	while ( ( p = strstr( p, key ) ) != NULL ) {
		if ( ( p == text || p[-1] == ' ' ) && p[keyLength] == '=' ) {
			return p + keyLength + 1;
		}
		p += keyLength;
	}
	return NULL;
}

static int Number( const char *text ) {
	return (int)strtol( text, NULL, 0 );
}

static void Configure( const char *arguments ) {
	const char *v;
	if ( ( v = Value( arguments, "initialized" ) ) != NULL ) glConfig.isInitialized = Number( v ) != 0;
	if ( ( v = Value( arguments, "maxsize" ) ) != NULL ) glConfig.maxTextureSize = Number( v );
	if ( ( v = Value( arguments, "compression" ) ) != NULL ) glConfig.textureCompressionAvailable = Number( v ) != 0;
	if ( ( v = Value( arguments, "palette" ) ) != NULL ) glConfig.sharedTexturePaletteAvailable = Number( v ) != 0;
	if ( ( v = Value( arguments, "aniso" ) ) != NULL ) glConfig.anisotropicAvailable = Number( v ) != 0;
	if ( ( v = Value( arguments, "lodbias" ) ) != NULL ) glConfig.textureLODBiasAvailable = Number( v ) != 0;
	if ( ( v = Value( arguments, "cubemap" ) ) != NULL ) glConfig.cubeMapAvailable = Number( v ) != 0;
	if ( ( v = Value( arguments, "units" ) ) != NULL ) glConfig.maxTextureUnits = Number( v );
	if ( ( v = Value( arguments, "imageunits" ) ) != NULL ) glConfig.maxTextureImageUnits = Number( v );
}

static void SetCVar( const char *name, const char *value ) {
	float f = (float)atof( value );
	fakeImageManager_t &g = *globalImages;
	if ( !strcmp( name, "usecompression" ) ) g.image_useCompression.value = f;
	else if ( !strcmp( name, "normalcompression" ) ) g.image_useNormalCompression.value = f;
	else if ( !strcmp( name, "allformats" ) ) g.image_useAllFormats.value = f;
	else if ( !strcmp( name, "downsize" ) ) g.image_downSize.value = f;
	else if ( !strcmp( name, "downsizelimit" ) ) g.image_downSizeLimit.value = f;
	else if ( !strcmp( name, "downsizespecular" ) ) g.image_downSizeSpecular.value = f;
	else if ( !strcmp( name, "downsizespecularlimit" ) ) g.image_downSizeSpecularLimit.value = f;
	else if ( !strcmp( name, "downsizebump" ) ) g.image_downSizeBump.value = f;
	else if ( !strcmp( name, "downsizebumplimit" ) ) g.image_downSizeBumpLimit.value = f;
	else if ( !strcmp( name, "forcedownsize" ) ) g.image_forceDownSize.value = f;
	else if ( !strcmp( name, "colormips" ) ) g.image_colorMipLevels.value = f;
	else if ( !strcmp( name, "minfilter" ) ) g.textureMinFilter = (int)strtol( value, NULL, 0 );
	else if ( !strcmp( name, "maxfilter" ) ) g.textureMaxFilter = (int)strtol( value, NULL, 0 );
	else if ( !strcmp( name, "anisotropy" ) ) g.textureAnisotropy = f;
	else if ( !strcmp( name, "lodbias" ) ) g.textureLODBias = f;
	else if ( !strcmp( name, "ignoreerrors" ) ) r_ignoreGLErrors.value = f;
	else if ( !strcmp( name, "developer" ) ) com_developer.value = f;
	else if ( !strcmp( name, "lowresfx" ) ) cvarSystemObject.lowresFullscreenFX = f != 0;
	else {
		fprintf( stderr, "unknown cvar: %s\n", name );
		exit( 3 );
	}
}

static char *Split( char *text ) {
	char *rest = strchr( text, ' ' );
	if ( rest == NULL ) {
		return text + strlen( text );
	}
	*rest++ = 0;
	while ( *rest == ' ' ) rest++;
	return rest;
}

static idImage *Image( const char *text ) {
	idImage *image = images[Number( text )];
	if ( image == NULL ) {
		fprintf( stderr, "no image %s\n", text );
		exit( 3 );
	}
	return image;
}

static void Run( char *line ) {
	char *arguments = Split( line );
	char *a[10];
	int count = 0;
	char copy[1024];
	strcpy( copy, arguments );
	for ( char *p = strtok( copy, " " ); p != NULL && count < 10; p = strtok( NULL, " " ) ) {
		a[count++] = p;
	}
	if ( !strcmp( line, "config" ) ) {
		Configure( arguments );
	} else if ( !strcmp( line, "cvar" ) ) {
		SetCVar( a[0], a[1] );
	} else if ( !strcmp( line, "answer" ) ) {
		errorAnswers.push_back( (unsigned)strtoul( a[1], NULL, 0 ) );
	} else if ( !strcmp( line, "image" ) ) {
		idImage *image = new idImage();
		image->imgName = idStr( a[1] );
		for ( int i = 0; generators[i].name != NULL; i++ ) {
			if ( !strcmp( generators[i].name, a[1] ) ) {
				image->generatorFunction = generators[i].function;
			}
		}
		images[Number( a[0] )] = image;
	} else if ( !strcmp( line, "generate" ) ) {
		idImage *image = Image( a[0] );
		int width = Number( a[1] ), height = Number( a[2] );
		byte *pixels = (byte *)malloc( width * height * 4 );
		seedState = (unsigned)strtoul( a[8], NULL, 0 );
		FillPattern( pixels, width * height, a[7] );
		try {
			image->GenerateImage( pixels, width, height, (textureFilter_t)Number( a[3] ), Number( a[4] ) != 0,
				(textureRepeat_t)Number( a[5] ), (textureDepth_t)Number( a[6] ) );
		} catch ( ... ) {
			free( pixels );
			throw;
		}
		free( pixels );
	} else if ( !strcmp( line, "cube" ) ) {
		idImage *image = Image( a[0] );
		int size = Number( a[1] );
		byte *faces[6];
		seedState = (unsigned)strtoul( a[6], NULL, 0 );
		for ( int i = 0; i < 6; i++ ) {
			faces[i] = (byte *)malloc( size * size * 4 );
			FillPattern( faces[i], size * size, a[5] );
		}
		try {
			image->GenerateCubeImage( (const byte **)faces, size, (textureFilter_t)Number( a[2] ), Number( a[3] ) != 0,
				(textureDepth_t)Number( a[4] ) );
		} catch ( ... ) {
			for ( int i = 0; i < 6; i++ ) free( faces[i] );
			throw;
		}
		for ( int i = 0; i < 6; i++ ) free( faces[i] );
	} else if ( !strcmp( line, "copy" ) ) {
		Image( a[0] )->CopyFramebuffer( Number( a[1] ), Number( a[2] ), Number( a[3] ), Number( a[4] ), Number( a[5] ) != 0 );
	} else if ( !strcmp( line, "scratch" ) ) {
		idImage *image = Image( a[0] );
		int cols = Number( a[1] ), rows = Number( a[2] );
		byte *pixels = (byte *)malloc( cols * rows * 4 );
		seedState = (unsigned)strtoul( a[4], NULL, 0 );
		FillPattern( pixels, cols * rows, a[3] );
		try {
			image->UploadScratch( pixels, cols, rows );
		} catch ( ... ) {
			free( pixels );
			throw;
		}
		free( pixels );
	} else if ( !strcmp( line, "default" ) ) {
		Image( a[0] )->MakeDefault();
	} else if ( !strcmp( line, "bind" ) ) {
		Image( a[0] )->Bind();
	} else if ( !strcmp( line, "purge" ) ) {
		Image( a[0] )->PurgeImage();
	} else if ( !strcmp( line, "tmu" ) ) {
		GL_SelectTexture( Number( a[0] ) );
	} else if ( !strcmp( line, "dump" ) ) {
		idImage *image = Image( a[0] );
		Line( "IMAGE %d texnum=%u type=%d format=%d mono=%d upload=%dx%d defaulted=%d filter=%d repeat=%d depth=%d",
			Number( a[0] ), image->texnum, (int)image->type, image->internalFormat, image->isMonochrome ? 1 : 0,
			image->uploadWidth, image->uploadHeight, image->defaulted ? 1 : 0, (int)image->filter, (int)image->repeat,
			(int)image->depth );
	} else {
		fprintf( stderr, "unknown command: %s\n", line );
		exit( 3 );
	}
}

int main( int argc, char **argv ) {
	if ( argc != 3 ) {
		fprintf( stderr, "usage: harness_images <scenario.scn> <golden.txt>\n" );
		return 2;
	}
	FILE *in = fopen( argv[1], "rt" );
	if ( in == NULL ) {
		fprintf( stderr, "cannot read %s\n", argv[1] );
		return 2;
	}
	// text mode: CRLF line ends, as the other data files of the repository
	out = fopen( argv[2], "wt" );
	if ( out == NULL ) {
		fprintf( stderr, "cannot write %s\n", argv[2] );
		return 2;
	}
	idMath::Init();
	memset( &backEnd, 0, sizeof( backEnd ) );
	char line[1024];
	while ( fgets( line, sizeof( line ), in ) != NULL ) {
		size_t length = strlen( line );
		while ( length > 0 && ( line[length - 1] == '\n' || line[length - 1] == '\r' || line[length - 1] == ' ' ) ) {
			line[--length] = 0;
		}
		char *start = line;
		while ( *start == ' ' || *start == '\t' ) start++;
		if ( *start == 0 || *start == '#' ) {
			continue;
		}
		Line( "> %s", start );
		try {
			Run( start );
		} catch ( harnessError_t & ) {
			// common->Error: the call stops here, the next command goes on
		}
	}
	fclose( in );
	fclose( out );
	return 0;
}
