{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the directory of the lumps for the renderer library    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.LumpDirectory;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Renderer.Types,
  DelphiDoom.Renderer.Intf;

type
  /// <summary>The lumps of the WAD of the engine (w_wad), for the ranges of flats and sprites</summary>
  TEngineRendererLumpDirectory = class(TInterfacedObject, IRendererLumpDirectory)
  public
    /// <summary>
    ///   Returns the total number of lumps of the loaded WADs (W_NumLumps), used by the renderer to size the ranges
    ///   of flats and sprites.
    /// </summary>
    function LumpCount: Integer;
    /// <summary>
    ///   Returns the 8 character name of lump ALump (W_GetNameForNum) copied into a TRendererLumpName.
    /// </summary>
    function LumpName(ALump: Integer): TRendererLumpName;
    /// <summary>
    ///   Returns the number of the first lump called AName (W_CheckFirstNumForName), or -1 if there is none; used to
    ///   find the start marker of a range.
    /// </summary>
    function FirstLumpNamed(const AName: string): Integer;
    /// <summary>
    ///   Returns the number of the last lump called AName (W_CheckNumForName searches from the end, so a later WAD
    ///   wins), or -1 if there is none.
    /// </summary>
    function LastLumpNamed(const AName: string): Integer;
  end;

implementation

uses
  w_wad;

{ TEngineRendererLumpDirectory }

function TEngineRendererLumpDirectory.LumpCount: Integer;
begin
  Result := TWadRoutines.W_NumLumps;
end;

function TEngineRendererLumpDirectory.LumpName(ALump: Integer): TRendererLumpName;
var
  LName: char8_t;
begin
  LName := TWadRoutines.W_GetNameForNum(ALump);
  Move(LName, Result, SizeOf(Result));
end;

function TEngineRendererLumpDirectory.FirstLumpNamed(const AName: string): Integer;
begin
  Result := TWadRoutines.W_CheckFirstNumForName(AName);
end;

function TEngineRendererLumpDirectory.LastLumpNamed(const AName: string): Integer;
begin
  Result := TWadRoutines.W_CheckNumForName(AName);
end;

end.
