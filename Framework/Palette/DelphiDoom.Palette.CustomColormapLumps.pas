{******************************************************************************}
{                                                                              }
{  DelphiDoom: palette library - the lumps of the custom colormaps             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  Port of the scan of R_InitCustomColormaps of r_colormaps.pas                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Palette.CustomColormapLumps;

{$I DelphiDoom.Palette.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections;

type
  /// <summary>
  ///   The lumps between C_START and C_END, the colormaps of BOOM. The position of a lump in
  ///   the answer is the number of its colormap (the savegames keep it)
  /// </summary>
  TCustomColormapLumps = class sealed
  public
    /// <summary>
    ///   The indexes of the lumps of the colormaps. There can be more blocks of markers, and a
    ///   block without C_END goes on to the last lump. Of two colormaps with the same name only
    ///   the later one is kept, at the end of the list. Markers and names are compared without
    ///   regard to the case of the ASCII letters
    /// </summary>
    /// <param name="ANames">The names of all the lumps, in the order of the directory</param>
    class function Select(const ANames: TArray<string>): TArray<Integer>; static;
  end;

implementation

const
  SColormapsStart = 'C_START';
  SColormapsEnd = 'C_END';

{ TCustomColormapLumps }

class function TCustomColormapLumps.Select(const ANames: TArray<string>): TArray<Integer>;
var
  LInColormaps: Boolean;
  LIndex: Integer;
  LEntry: Integer;
  LLumps: TList<Integer>;
begin
  LInColormaps := False;
  LLumps := TList<Integer>.Create;
  try
    for LIndex := 0 to High(ANames) do
      if SameText(ANames[LIndex], SColormapsStart) then
        LInColormaps := True
      else if SameText(ANames[LIndex], SColormapsEnd) then
        LInColormaps := False
      else if LInColormaps then
      begin
        for LEntry := LLumps.Count - 1 downto 0 do
          if SameText(ANames[LLumps[LEntry]], ANames[LIndex]) then
            LLumps.Delete(LEntry);
        LLumps.Add(LIndex);
      end;

    Result := LLumps.ToArray;
  finally
    LLumps.Free;
  end;
end;

end.
