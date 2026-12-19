{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the sprite lumps of the WAD for the renderer library   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.SpriteSource;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Renderer.Types,
  DelphiDoom.Renderer.Intf;

type
  /// <summary>
  ///   Gives the builder of the sprite definitions the sprite lumps that R_InitSpriteLumps
  ///   found (the globals of r_data, read when the sprites are built), the lump names of the
  ///   WAD and the state of the game that R_InitSpriteDefs used to read
  /// </summary>
  TEngineRendererSpriteSource = class(TInterfacedObject, IRendererSpriteSource)
  public
    /// <summary>
    ///   Returns the global firstspritelump of r_data, the first lump of the sprite marker range found by
    ///   R_InitSpriteLumps.
    /// </summary>
    function FirstLump: Integer;
    /// <summary>
    ///   Returns the global lastspritelump of r_data, the last lump of the sprite range.
    /// </summary>
    function LastLump: Integer;
    /// <summary>
    ///   Returns the spritepresent flag of r_data for lump ALump, indexed relative to the first sprite lump; True
    ///   when the lump was found as a sprite.
    /// </summary>
    function IsPresent(ALump: Integer): Boolean;
    /// <summary>
    ///   Returns the 8 character name of lump ALump copied from the directory (W_GetNameForNum).
    /// </summary>
    function LumpName(ALump: Integer): TRendererLumpName;
    /// <summary>
    ///   Returns the lump to use for the sprite of ALump: when the game is modified (modifiedgame) it looks the name
    ///   up again so a PWAD lump wins, otherwise ALump itself.
    /// </summary>
    function PatchedLump(ALump: Integer): Integer;
    /// <summary>
    ///   Returns the devparm flag, True when the game was started with -devparm so extra messages are shown while
    ///   building the sprites.
    /// </summary>
    function DeveloperMode: Boolean;
  end;

implementation

uses
  d_main,
  doomstat,
  r_data,
  w_wad;

{ TEngineRendererSpriteSource }

function TEngineRendererSpriteSource.FirstLump: Integer;
begin
  Result := TRendererData.firstspritelump;
end;

function TEngineRendererSpriteSource.LastLump: Integer;
begin
  Result := TRendererData.lastspritelump;
end;

function TEngineRendererSpriteSource.IsPresent(ALump: Integer): Boolean;
begin
  Result := TRendererData.spritepresent[ALump - TRendererData.firstspritelump];
end;

function TEngineRendererSpriteSource.LumpName(ALump: Integer): TRendererLumpName;
var
  LName: char8_t;
begin
  LName := TWadRoutines.W_GetNameForNum(ALump);
  Move(LName, Result, SizeOf(Result));
end;

function TEngineRendererSpriteSource.PatchedLump(ALump: Integer): Integer;
begin
  if TGameStatState.modifiedgame then
    Result := TWadRoutines.W_GetNumForName(TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(ALump)))
  else
    Result := ALump;
end;

function TEngineRendererSpriteSource.DeveloperMode: Boolean;
begin
  Result := TMainRoutines.devparm;
end;

end.
