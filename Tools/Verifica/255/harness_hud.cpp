// Issue #255 (Doom 3, the hud of the player): driver of the parity harness of the hud part of idPlayer.
// Written for this repository (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with idMath::FtoiFast
// as rintf, as the view harness) and with the REAL code that Build-Harness-Hud.ps1 cuts out of Reference\doom3\neo at build time and
// puts where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   framework\Common.h  STRTABLE_ID, STRTABLE_ID_LENGTH
//   game\Player.h       MAX_WEAPONS, idItemInfo, idObjectiveInfo
//   game\Player.cpp     idInventory::AddPickupName, idPlayer::UpdateHudAmmo, UpdateHudStats, UpdateHudWeapon, DrawHUD, UpdateHud,
//                       GiveInventoryItem, GiveObjective, CompleteObjective, GiveVideo, ShowTip, HideTip, ShowObjective, HideObjective
// The rest of the player is a fake: the guis write every call as a line (the format of TD3FakeHudGui of the tests), the weapon gives
// the values of the scenario, the language dictionary is a table of the scenario.
//
// Usage: harness_hud.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   time <ms> | stats <health> <armor> <heartRate> <stamina> <maxStamina>
//   weapon <present 0|1> <inclip> <available> <clipsize> <lowammo> <ready 0|1> <crosshair 0|1> <icon>
//   slots <weapons> <ideal> | def <slot> <name> | lang <id> <text>
//   camera 0|1 | spectating 0|1 | showhud 0|1 | showpct <n> | levelmeter <n> | projectiles <fired> <hits>
//   draw | updatehud | stats_hud | ammo_hud | weapon_hud <flash 0|1> | pulse ammo|armor|weapon
//   pickup <name> [<icon>] | invitem <name> [<icon>] | video <name> [<inv_name> [<inv_icon>]]
//   tip <title> <text> | hidetip | objective <title> | complete <title> | hideobjective
// GOLDEN: the calls of the guis and, after every command, "STATE pickups <n>"
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;

@@STRTABLE@@

@@PLAYER_H@@

class idUserInterface {
public:
	const char *name;
	idUserInterface( const char *n ) : name( n ) {}
	void SetStateString( const char *key, const char *value ) { fprintf( g_out, "%s STR %s \"%s\"\n", name, key, value ); }
	void SetStateBool( const char *key, const bool value ) { fprintf( g_out, "%s BOOL %s %d\n", name, key, value ? 1 : 0 ); }
	void SetStateInt( const char *key, const int value ) { fprintf( g_out, "%s INT %s %d\n", name, key, value ); }
	void SetStateFloat( const char *key, const float value ) {
		unsigned int u; memcpy( &u, &value, 4 ); fprintf( g_out, "%s FLOAT %s %08X\n", name, key, u );
	}
	void HandleNamedEvent( const char *eventName ) { fprintf( g_out, "%s EVENT %s\n", name, eventName ); }
	const char *Redraw( int time ) { fprintf( g_out, "%s REDRAW %d\n", name, time ); return ""; }
	void StateChanged( int time, bool redraw = false ) { fprintf( g_out, "%s STATECHANGED %d\n", name, time ); }
};

class HLangDict {
public:
	idDict table;
	const char *GetString( const char *id ) const { return table.GetString( id, id ); }
};
class HCommon { public: HLangDict dict; HLangDict *GetLanguageDict( void ) { return &dict; } };
static HCommon g_hcommon;
class HCVarSystem { public: int levelMeter; int GetCVarInteger( const char *name ) { return levelMeter; } };
static HCVarSystem g_hcvars;

class HCVar {
public:
	float value;
	HCVar( float v ) : value( v ) {}
	float GetFloat( void ) const { return value; }
	int GetInteger( void ) const { return (int)value; }
	bool GetBool( void ) const { return value != 0.0f; }
};
static HCVar pm_stamina( 24.0f ), g_showHud( 1.0f ), g_showProjectilePct( 0.0f );

class idWeapon {
public:
	int inclip, available, clipsize, lowammo;
	bool ready, crosshair;
	idStr icon;
	int AmmoInClip( void ) const { return inclip; }
	int AmmoAvailable( void ) const { return available; }
	bool IsReady( void ) const { return ready; }
	int ClipSize( void ) const { return clipsize; }
	int LowAmmo( void ) const { return lowammo; }
	const char *Icon( void ) const { return icon.c_str(); }
	bool ShowCrosshair( void ) const { return crosshair; }
	void UpdateGUI( void ) {}
};
class HWeaponPtr { public: idWeapon *w; idWeapon *GetEntity( void ) const { return w; } };

class idEntity { public: bool IsType( int ) const { return false; } };
enum { GAME_SP = 0, GAME_TDM = 3 };
class HUserInfo { public: const char *GetString( const char * ) const { return ""; } };
class idGameLocal {
public:
	int time, realClientTime, localClientNum, gameType;
	bool isMultiplayer;
	bool camera;
	idEntity *entities[ 1 ];
	HUserInfo userInfo[ 1 ];
	idGameLocal( void ) : time( 0 ), realClientTime( 0 ), localClientNum( 0 ), gameType( GAME_SP ), isMultiplayer( false ), camera( false ) {
		entities[ 0 ] = NULL;
	}
	idEntity *GetCamera( void ) const { static idEntity cam; return camera ? &cam : NULL; }
};
static idGameLocal gameLocal;

class HPDA { public: void AddEmail( const char * ) {} };
class idEventDef {};
static idEventDef EV_Player_HideTip;
enum { INFLUENCE_NONE = 0 };
// the channel of the sounds of UpdateHudStats (healthPulse, healthTake: never set here)
enum { SND_CHANNEL_ITEM = 0 };

class idInventory {
public:
	int armor, weapons;
	int nextItemPickup, nextItemNum, onePickupTime;
	bool ammoPulse, weaponPulse, armorPulse;
	idList<idItemInfo> pickupItemNames;
	idList<idObjectiveInfo> objectiveNames;
	idList<idDict *> items;
	idStrList videos, emails;
	idInventory( void ) : armor( 0 ), weapons( 0 ), nextItemPickup( 0 ), nextItemNum( 1 ), onePickupTime( 0 ), ammoPulse( false ),
		weaponPulse( false ), armorPulse( false ) {}
	void AddPickupName( const char *name, const char *icon );
};

class idPlayer : public idEntity {
public:
	static int Type;
	idUserInterface *hud, *cursor;
	idUserInterface *objectiveSystem;
	HWeaponPtr weapon;
	idInventory inventory;
	idDict spawnArgs;
	int entityNumber, health, heartRate, idealWeapon, influenceActive, MPAim, lastMPAimTime, MPAimFadeTime, team;
	int numProjectilesFired, numProjectileHits, spectator;
	float stamina, colorBarIndex;
	bool healthPulse, healthTake, privateCameraView, spectating, MPAimHighlight, isLagged, tipUp, objectiveUp;
	idPlayer( void ) : hud( NULL ), cursor( NULL ), objectiveSystem( NULL ), entityNumber( 0 ), health( 100 ), heartRate( 70 ), idealWeapon( 0 ),
		influenceActive( 0 ), MPAim( -1 ), lastMPAimTime( 0 ), MPAimFadeTime( 0 ), team( 0 ), numProjectilesFired( 0 ),
		numProjectileHits( 0 ), spectator( 0 ), stamina( 0.0f ), colorBarIndex( 0.0f ), healthPulse( false ), healthTake( false ),
		privateCameraView( false ), spectating( false ), MPAimHighlight( false ), isLagged( false ), tipUp( false ),
		objectiveUp( false ) {}
	bool StartSound( const char *name, int channel, int flags, bool broadcast, int *length ) {
		fprintf( g_out, "SOUND %s\n", name ); return true;
	}
	bool GuiActive( void ) { return false; }
	bool PostEventSec( const idEventDef *ev, float time ) { fprintf( g_out, "POSTEVENT\n" ); return true; }
	HPDA *GetPDA( void ) { static HPDA pda; return &pda; }
	void UpdateHudAmmo( idUserInterface *_hud );
	void UpdateHudStats( idUserInterface *_hud );
	void UpdateHudWeapon( bool flashWeapon = true );
	void DrawHUD( idUserInterface *_hud );
	void UpdateHud( void );
	bool GiveInventoryItem( idDict *item );
	void GiveObjective( const char *title, const char *text, const char *screenshot );
	void CompleteObjective( const char *title );
	void GiveVideo( const char *videoName, idDict *item );
	void ShowTip( const char *title, const char *tip, bool autoHide );
	void HideTip( void );
	void ShowObjective( const char *obj );
	void HideObjective( void );
};

int idPlayer::Type = 1;

// ------------------------------------------------------------------------------------------ the REAL code
#define common ( &g_hcommon )
#define cvarSystem ( &g_hcvars )

@@BODIES@@

#undef common
#undef cvarSystem

// ------------------------------------------------------------------------------------------ the driver

static std::vector<idStr> Split( const idStr &line ) {
	std::vector<idStr> r;
	int i = 0;
	while ( i < line.Length() ) {
		while ( i < line.Length() && ( line[i] == ' ' || line[i] == '\t' ) ) i++;
		if ( i >= line.Length() ) break;
		int j = i;
		while ( j < line.Length() && line[j] != ' ' && line[j] != '\t' ) j++;
		r.push_back( line.Mid( i, j - i ) );
		i = j;
	}
	return r;
}
static float F( const idStr &s ) { return (float)atof( s.c_str() ); }
static int I( const idStr &s ) { return atoi( s.c_str() ); }
static idStr W( const std::vector<idStr> &w, size_t i ) { return i < w.size() ? w[i] : idStr( "" ); }

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_hud <scenario> <golden>\n" ); return 2; }
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	Swap_Init();
	idMath::Init();
	idStr::InitMemory();
	idLib::sys = sys;
	idLib::common = common;
	FILE *in = fopen( argv[1], "rb" );
	if ( !in ) { printf( "cannot read %s\n", argv[1] ); return 2; }
	g_out = fopen( argv[2], "wb" );
	if ( !g_out ) { printf( "cannot write %s\n", argv[2] ); return 2; }

	idUserInterface hud( "guis/hud.gui" ), cursor( "guis/cursor.gui" );
	idWeapon weapon;
	weapon.inclip = 0; weapon.available = -1; weapon.clipsize = 0; weapon.lowammo = 0; weapon.ready = true; weapon.crosshair = true;
	idPlayer player;
	player.hud = &hud;
	player.cursor = &cursor;
	player.weapon.w = &weapon;
	g_hcvars.levelMeter = 0;
	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		if ( c == "time" ) { gameLocal.time = I( w[1] ); gameLocal.realClientTime = gameLocal.time; }
		else if ( c == "stats" ) {
			player.health = I( w[1] ); player.inventory.armor = I( w[2] ); player.heartRate = I( w[3] ); player.stamina = F( w[4] );
			pm_stamina.value = F( w[5] );
		}
		else if ( c == "weapon" ) {
			player.weapon.w = ( I( w[1] ) != 0 ) ? &weapon : NULL;
			weapon.inclip = I( w[2] ); weapon.available = I( w[3] ); weapon.clipsize = I( w[4] ); weapon.lowammo = I( w[5] );
			weapon.ready = I( w[6] ) != 0; weapon.crosshair = I( w[7] ) != 0; weapon.icon = W( w, 8 );
		}
		else if ( c == "slots" ) { player.inventory.weapons = I( w[1] ); player.idealWeapon = I( w[2] ); }
		else if ( c == "def" ) { player.spawnArgs.Set( va( "def_weapon%d", I( w[1] ) ), W( w, 2 ) ); }
		else if ( c == "lang" ) { g_hcommon.dict.table.Set( w[1], W( w, 2 ) ); }
		else if ( c == "camera" ) { gameLocal.camera = I( w[1] ) != 0; }
		else if ( c == "spectating" ) { player.spectating = I( w[1] ) != 0; }
		else if ( c == "showhud" ) { g_showHud.value = F( w[1] ); }
		else if ( c == "showpct" ) { g_showProjectilePct.value = F( w[1] ); }
		else if ( c == "levelmeter" ) { g_hcvars.levelMeter = I( w[1] ); }
		else if ( c == "projectiles" ) { player.numProjectilesFired = I( w[1] ); player.numProjectileHits = I( w[2] ); }
		// idPlayerView::SingleView: a spectator returns before DrawHUD
		else if ( c == "draw" ) { if ( !player.spectating ) player.DrawHUD( player.hud ); }
		else if ( c == "updatehud" ) { player.UpdateHud(); }
		else if ( c == "stats_hud" ) { player.UpdateHudStats( player.hud ); }
		else if ( c == "ammo_hud" ) { player.UpdateHudAmmo( player.hud ); }
		else if ( c == "weapon_hud" ) { player.UpdateHudWeapon( I( w[1] ) != 0 ); }
		else if ( c == "pulse" ) {
			if ( w[1] == "ammo" ) player.inventory.ammoPulse = true;
			else if ( w[1] == "armor" ) player.inventory.armorPulse = true;
			else player.inventory.weaponPulse = true;
		}
		else if ( c == "pickup" ) { player.inventory.AddPickupName( w[1], W( w, 2 ) ); }
		else if ( c == "invitem" ) {
			idDict item; item.Set( "inv_name", w[1] ); item.Set( "inv_icon", W( w, 2 ) ); player.GiveInventoryItem( &item );
		}
		else if ( c == "video" ) {
			if ( w.size() > 2 ) {
				idDict item; item.Set( "inv_name", w[2] ); item.Set( "inv_icon", W( w, 3 ) ); player.GiveVideo( w[1], &item );
			} else {
				player.GiveVideo( w[1], NULL );
			}
		}
		else if ( c == "tip" ) { player.ShowTip( w[1], W( w, 2 ), false ); }
		else if ( c == "hidetip" ) { player.HideTip(); }
		else if ( c == "objective" ) { player.GiveObjective( w[1], "", "" ); }
		else if ( c == "complete" ) { player.CompleteObjective( w[1] ); }
		else if ( c == "hideobjective" ) { player.HideObjective(); }
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); }
		fprintf( g_out, "STATE pickups %d\n", player.inventory.pickupItemNames.Num() );
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
