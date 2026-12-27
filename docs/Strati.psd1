# Issue #219: manifesto degli strati. Letto da Tools\Verifica\219\Controlla-Strati.ps1.
# Versione leggibile e motivata: docs\STRATI.md. Solo caratteri ASCII.
#
# Regola: uno STRATO puo' usare solo strati uguali o piu' bassi (Livello); un MODULO puo' usare
# tutti gli strati, se stesso e i moduli elencati in Ammessi (di solito nessuno).
@{
  Versione = 1

  Strati = @(
    @{ Nome = 'L0'; Tipo = 'Strato'; Livello = 0; Titolo = 'Fondazione' }
    @{ Nome = 'L1'; Tipo = 'Strato'; Livello = 1; Titolo = 'Formati e codec' }
    @{ Nome = 'L2'; Tipo = 'Strato'; Livello = 2; Titolo = 'Servizi di runtime' }
    @{ Nome = 'L3'; Tipo = 'Strato'; Livello = 3; Titolo = 'Piattaforma e scripting' }
    @{ Nome = 'IdTech1'; Tipo = 'Modulo'; Ammessi = @(); Titolo = 'id Tech 1: Base, giochi id, librerie id' }
    @{ Nome = 'IdTech4'; Tipo = 'Modulo'; Ammessi = @(); Titolo = 'Porte di id Tech 3 e 4' }
    @{ Nome = 'Games'; Tipo = 'Modulo'; Ammessi = @(); Titolo = 'Giochi non id: Xcom, Keen, Greed, War, Racing' }
    @{ Nome = 'Strumenti'; Tipo = 'Modulo'; Ammessi = @('IdTech1'); Titolo = 'Strumenti: IDE, editor, Launcher' }
  )

  # Cartelle scartate nella ricerca dei .pas (a qualunque profondita').
  Escluse = @('Tests', 'Tools', 'Reference', 'bin', 'dcu', '__history', 'Win32', 'Win64')

  # Aree che per il grafo contano come una sola (stessi nomi di unit in piu' cartelle).
  Gruppi = @{
    'IdTech1\Doom' = 'GiochiId'
    'IdTech1\Heretic' = 'GiochiId'
    'IdTech1\Hexen' = 'GiochiId'
    'IdTech1\Strife' = 'GiochiId'
  }

  Aree = @{
    # L0
    'Framework\Matematica\IdLib' = 'L0'
    'Framework\Matematica\Geometry' = 'L0'
    'Framework\Base\Logging' = 'L0'
    'Framework\Sistema\Platform' = 'L0'
    'Framework\Base\Bytes' = 'L0'
    'Framework\Base\Clock' = 'L0'
    'Framework\Base\Threading' = 'L0'
    'Framework\Formati\Zlib' = 'L0'
    'Framework\Base\Yaml' = 'L0'
    'Framework\Matematica\MathCore' = 'L0'
    'Framework\Matematica\GameMath' = 'L0'
    'Framework\Sistema\NetTransport' = 'L0'
    'Framework\Base\Configuration' = 'L0'
    'Framework\Base\CommandLine' = 'L0'
    # L1
    'Framework\Formati\Cinematic' = 'L1'
    'Framework\Formati\Compression' = 'L1'
    'Framework\Formati\Png' = 'L1'
    'Framework\Formati\Jpeg' = 'L1'
    'Framework\Audio\Formati\Ogg' = 'L1'
    'Framework\Audio\Formati\Mp3' = 'L1'
    'Framework\Audio\Formati\Sndfile' = 'L1'
    'Framework\Audio\Formati\Sound' = 'L1'
    'Framework\Audio\Formati\Mikmod' = 'L1'
    'Framework\Audio\Midi\Xmi' = 'L1'
    'Framework\Audio\Midi\M2m' = 'L1'
    'Framework\Audio\Midi\Midi' = 'L1'
    'Framework\Audio\Midi\Opl' = 'L1'
    'Framework\Formati\Imaging' = 'L1'
    'Framework\Formati\Palette' = 'L1'
    'Framework\Formati\Wad' = 'L1'
    'Framework\Formati\Texture' = 'L1'
    'Framework\Formati\Anm' = 'L1'
    'Framework\Formati\Flic' = 'L1'
    # L2
    'Framework\Formati\Models' = 'L2'
    'Framework\Audio' = 'L2'
    'Framework\AudioMix' = 'L2'
    'Framework\Sistema\Input' = 'L2'
    'Framework\Sistema\Video' = 'L2'
    'Framework\Base\Console' = 'L2'
    'Framework\Sistema\Screenshot' = 'L2'
    'Framework\Base\Scanner' = 'L2'
    'Framework\Base\Serializer' = 'L2'
    # L3
    'Framework\Sistema\GameHost' = 'L3'
    'Framework\Sistema\OpenGlBinding' = 'L3'
    'Framework\Sistema\OpenGlBinding\Recorder' = 'L3'
    'Framework\Scripting\PascalScript' = 'L3'
    'Framework\Scripting\Script' = 'L3'
    'Framework\Scripting\ScriptHost' = 'L3'
    'Framework\Scripting\Ddc' = 'L3'
    # IdTech1
    'IdTech1\Zone' = 'IdTech1'
    'IdTech1\Acs' = 'IdTech1'
    'IdTech1\ScriptEngine' = 'IdTech1'
    'IdTech1\Actions' = 'IdTech1'
    'IdTech1\ActorDef' = 'IdTech1'
    'IdTech1\Automap' = 'IdTech1'
    'IdTech1\Blockmap' = 'IdTech1'
    'IdTech1\Definitions' = 'IdTech1'
    'IdTech1\Dehacked' = 'IdTech1'
    'IdTech1\DynLights' = 'IdTech1'
    'IdTech1\Demo' = 'IdTech1'
    'IdTech1\Endoom' = 'IdTech1'
    'IdTech1\Glbsp' = 'IdTech1'
    'IdTech1\Hud' = 'IdTech1'
    'IdTech1\Info' = 'IdTech1'
    'IdTech1\Iwad' = 'IdTech1'
    'IdTech1\MapInfo' = 'IdTech1'
    'IdTech1\MusInfo' = 'IdTech1'
    'IdTech1\Net' = 'IdTech1'
    'IdTech1\Nodes' = 'IdTech1'
    'IdTech1\Obituary' = 'IdTech1'
    'IdTech1\Renderer' = 'IdTech1'
    'IdTech1\Specials' = 'IdTech1'
    'IdTech1\TableExport' = 'IdTech1'
    'IdTech1\TextureDefs' = 'IdTech1'
    'IdTech1\Thinkers' = 'IdTech1'
    'IdTech1\Udmf' = 'IdTech1'
    'IdTech1\Voxel' = 'IdTech1'
    'IdTech1\GlAutomap' = 'IdTech1'
    'IdTech1\GlContext' = 'IdTech1'
    'IdTech1\GlLevel' = 'IdTech1'
    'IdTech1\GlMath' = 'IdTech1'
    'IdTech1\GlScene' = 'IdTech1'
    'IdTech1\GlTexture' = 'IdTech1'
    'IdTech1\OpenGl\Legacy' = 'IdTech1'
    'IdTech1\EngineSystem' = 'IdTech1'
    'IdTech1\GameState' = 'IdTech1'
    'IdTech1\GameData' = 'IdTech1'
    'IdTech1\IdTech' = 'IdTech1'
    'IdTech1\Parity' = 'IdTech1'
    'IdTech1\Radix' = 'IdTech1'
    'IdTech1\Speed' = 'IdTech1'
    # IdTech4
    'IdTech4\Collision' = 'IdTech4'
    'IdTech4\MapFile' = 'IdTech4'
    'IdTech4\Decl' = 'IdTech4'
    'IdTech4\Gui' = 'IdTech4'
    'IdTech4\BotAi' = 'IdTech4'
    'IdTech4\Aas' = 'IdTech4'
    'IdTech4\Qvm' = 'IdTech4'
    'IdTech4\Q3Host' = 'IdTech4'
    'IdTech4\Q3Render' = 'IdTech4'
    'IdTech4\Quake3' = 'IdTech4'
    'IdTech4\D3Host' = 'IdTech4'
    'IdTech4\D3Game' = 'IdTech4'
    'IdTech4\D3Render' = 'IdTech4'
    'IdTech4\D3Backend' = 'IdTech4'
    'IdTech4\D3Sound' = 'IdTech4'
    'IdTech4\Doom3' = 'IdTech4'
    'IdTech4\Pmove' = 'IdTech4'
    'IdTech4\NetQ3' = 'IdTech4'
    'IdTech4\DoomScript' = 'IdTech4'
    # Giochi
    'Games\Keen' = 'Games'
    'Games\Greed' = 'Games'
    'Games\War' = 'Games'
    'Games\Racing' = 'Games'
    'Games\Xcom\Audio' = 'Games'
    'Games\Xcom\Basescape' = 'Games'
    'Games\Xcom\Battle' = 'Games'
    'Games\Xcom\BattleStates' = 'Games'
    'Games\Xcom\Battlescape' = 'Games'
    'Games\Xcom\Debriefing' = 'Games'
    'Games\Xcom\Engine' = 'Games'
    'Games\Xcom\Formats' = 'Games'
    'Games\Xcom\Geoscape' = 'Games'
    'Games\Xcom\Menu' = 'Games'
    'Games\Xcom\Mod' = 'Games'
    'Games\Xcom\Save' = 'Games'
    'Games\Xcom\Strategy' = 'Games'
    'Games\Xcom\Surface' = 'Games'
    'Games\Xcom\Ufopaedia' = 'Games'
    'Games\Xcom\Ui' = 'Games'
    # Strumenti
    'Strumenti\Ide' = 'Strumenti'
    'Strumenti\ToolsCore' = 'Strumenti'
    'Strumenti\EndoomEditor' = 'Strumenti'
    'Strumenti\Font' = 'Strumenti'
    'Strumenti\FontEditor' = 'Strumenti'
    'Strumenti\VoxelEditor' = 'Strumenti'
    'Strumenti\Launcher' = 'Strumenti'
    'Strumenti\Mcp' = 'Strumenti'
    # Cartelle dei prodotti
    'IdTech1\Base' = 'IdTech1'
    'IdTech1\Common' = 'IdTech1'
    'IdTech1\Doom' = 'IdTech1'
    'IdTech1\Heretic' = 'IdTech1'
    'IdTech1\Hexen' = 'IdTech1'
    'IdTech1\Strife' = 'IdTech1'
    'Games\OpenXcom' = 'Games'
    'Strumenti\DD_IDE' = 'Strumenti'
    'Strumenti\DD_Tools' = 'Strumenti'
  }

  # Difetti noti (censimento, docs\FRAMEWORK_CENSIMENTO.md). Ogni voce dice chi la toglie.
  # Massimo = numero di unit di arrivo distinte coperte: piu' unit e' una violazione nuova,
  # meno unit e' una eccezione da ridurre. Ciclo = insieme di aree che si usano a vicenda.
  Eccezioni = @(
    # --- #225: librerie miste (la parte generica va separata da quella di Doom) ---
    # Massimo 9 -> 19 con la #265 (S05): Racing.Intf separata in una unit per interfaccia, le stesse dipendenze contano piu' unit
    @{ Da = 'IdTech1\Speed'; A = 'Games\Racing'; Massimo = 19; Issue = 226
       Motivo = 'la cartella Speed ha Speed32 (corse, usa Racing) e SpeedHaste32 (motore id; ActorDefinitions, CarSpriteBuilder e SkyTextures usano Racing.Types e Racing.CarData): Speed32 usa anche le unit di IdTech1\Speed (modulo IdTech1), quindi spostarlo in Games cambierebbe questa eccezione in una Games -> IdTech1 senza toglierla'
    }
  )
}



