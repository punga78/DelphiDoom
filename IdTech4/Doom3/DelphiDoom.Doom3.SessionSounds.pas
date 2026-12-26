{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the sounds of the menus, counted      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SessionSounds;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Host.SessionMenu.Intf;

type
  /// <summary>
  ///   <c>ID3SessionSounds</c> without a menu sound world: the shaders the menus ask are counted (the program has no
  ///   audio; the menu sound world of the original is not made), the worlds that would play are remembered
  /// </summary>
  TD3SessionSounds = class(TInterfacedObject, ID3SessionSounds)
  strict private
    FPlayed: Integer;
    FLastShader: AnsiString;
    FMenuWorldPlaying: Boolean;
    FMenuWorldSwitches: Integer;
  public
    /// <summary>Counts the shader</summary>
    procedure PlayMenuShader(const AShader: AnsiString; const AChannel: Integer);
    /// <summary>Nothing: there are no emitters</summary>
    procedure ClearMenuEmitters;
    /// <summary>The menu world plays</summary>
    procedure PlayMenuWorld;
    /// <summary>The game world plays</summary>
    procedure PlayGameWorld;
    /// <summary>Counts the shader (the game sound world, as the menu world, is not heard here)</summary>
    procedure PlayGameShader(const AShader: AnsiString);
    /// <summary>The shaders the menus asked</summary>
    property Played: Integer read FPlayed;
    /// <summary>The last of them</summary>
    property LastShader: AnsiString read FLastShader;
    /// <summary>The menu sound world is the one that plays</summary>
    property MenuWorldPlaying: Boolean read FMenuWorldPlaying;
    /// <summary>Times the menu world started to play</summary>
    property MenuWorldSwitches: Integer read FMenuWorldSwitches;
  end;

implementation

procedure TD3SessionSounds.PlayMenuShader(const AShader: AnsiString; const AChannel: Integer);
begin
  Inc(FPlayed);
  FLastShader := AShader;
end;

procedure TD3SessionSounds.ClearMenuEmitters;
begin
end;

procedure TD3SessionSounds.PlayMenuWorld;
begin
  if not FMenuWorldPlaying then
    Inc(FMenuWorldSwitches);
  FMenuWorldPlaying := True;
end;

procedure TD3SessionSounds.PlayGameWorld;
begin
  FMenuWorldPlaying := False;
end;

procedure TD3SessionSounds.PlayGameShader(const AShader: AnsiString);
begin
  Inc(FPlayed);
  FLastShader := AShader;
end;

end.
