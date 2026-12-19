{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the subsector of a point for the renderer library      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.SubsectorLocator;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Renderer.Intf;

type
  /// <summary>
  ///   Finds the subsector of a point walking down the nodes of the level (R_PointInSubSectorClassic)
  ///   and refuses the point that is on the side of one of the segs of the subsector, as the
  ///   precalculation of R_PrecalcPointInSubSector did
  /// </summary>
  TEngineRendererSubsectorLocator = class(TInterfacedObject, IRendererSubsectorLocator)
  public
    /// <summary>
    ///   Finds the subsector containing the point AX, AY with R_PointInSubSectorClassic and returns its index in the
    ///   subsectors array. Returns -1 if the point lies on the side of one of the segs of that subsector, so the
    ///   precalculated lookup does not use it.
    /// </summary>
    function Locate(AX, AY: Integer): Integer;
  end;

implementation

uses
  r_defs,
  r_main,
  p_setup;

{ TEngineRendererSubsectorLocator }

function TEngineRendererSubsectorLocator.Locate(AX, AY: Integer): Integer;
var
  LSubsector: Psubsector_t;
  LIndex: Integer;
begin
  LSubsector := TRendererMain.R_PointInSubSectorClassic(AX, AY);
  for LIndex := 0 to LSubsector.numlines - 1 do
    if TRendererMain.R_PointOnSegSide(AX, AY, @TSetupBaseRoutines.segs[LSubsector.firstline + LIndex]) then
    begin
      Result := -1;
      Exit;
    end;
  Result := (NativeInt(LSubsector) - NativeInt(@TSetupBaseRoutines.subsectors[0])) div SizeOf(subsector_t);
end;

end.
