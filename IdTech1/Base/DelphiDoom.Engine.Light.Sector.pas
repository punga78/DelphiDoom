{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - a sector seen by the lights                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Light.Sector;

{$I Doom32.inc}

interface

uses
  r_defs,
  DelphiDoom.Thinkers.Light.Intf;

type
  /// <summary>
  ///   A sector of the level as the lights need it when they are made. It writes in the sector
  ///   itself (no copy): the light level and the special are 16 bit there, so a value that does
  ///   not fit is cut as it always was
  /// </summary>
  TEngineLightSector = class(TInterfacedObject, ILightSector)
  strict private
    FSector: Psector_t;
  public
    /// <summary>
    ///   Wraps the engine sector ASector (not copied: reads and writes go to the sector itself). Use Wrap when the
    ///   sector may be nil.
    /// </summary>
    constructor Create(ASector: Psector_t);
    /// <summary>The sector as an ILightSector; nil for a sector that does not exist</summary>
    class function Wrap(ASector: Psector_t): ILightSector; static;
    /// <summary>
    ///   Returns the lightlevel field of the wrapped sector.
    /// </summary>
    function GetLightLevel: Integer;
    /// <summary>
    ///   Writes AValue to the lightlevel of the sector. The field is 16 bit, so a value that does not fit is
    ///   truncated by the SmallInt cast.
    /// </summary>
    procedure SetLightLevel(AValue: Integer);
    /// <summary>
    ///   Returns the special (sector type) field of the wrapped sector.
    /// </summary>
    function GetSpecial: Integer;
    /// <summary>
    ///   Writes AValue to the special of the sector. The field is 16 bit, so a value that does not fit is truncated
    ///   by the SmallInt cast.
    /// </summary>
    procedure SetSpecial(AValue: Integer);
    /// <summary>
    ///   Returns the number of lines of the sector (linecount), which is the number of neighbor candidates.
    /// </summary>
    function GetNeighborCount: Integer;
    /// <summary>
    ///   Returns the sector on the other side of the line AIndex of this sector (getNextSector), wrapped, or nil when
    ///   the line has no other side.
    /// </summary>
    function GetNeighbor(AIndex: Integer): ILightSector;
    /// <summary>
    ///   Returns the raw Psector_t pointer of the wrapped sector, used to compare sectors or to find the engine
    ///   structure behind the interface.
    /// </summary>
    function GetHandle: Pointer;
  end;

implementation

uses
  p_spec;

{ TEngineLightSector }

constructor TEngineLightSector.Create(ASector: Psector_t);
begin
  inherited Create;
  FSector := ASector;
end;

class function TEngineLightSector.Wrap(ASector: Psector_t): ILightSector;
begin
  if not Assigned(ASector) then
    Result := nil
  else
    Result := TEngineLightSector.Create(ASector);
end;

function TEngineLightSector.GetLightLevel: Integer;
begin
  Result := FSector.lightlevel;
end;

procedure TEngineLightSector.SetLightLevel(AValue: Integer);
begin
  FSector.lightlevel := SmallInt(AValue);
end;

function TEngineLightSector.GetSpecial: Integer;
begin
  Result := FSector.special;
end;

procedure TEngineLightSector.SetSpecial(AValue: Integer);
begin
  FSector.special := SmallInt(AValue);
end;

function TEngineLightSector.GetNeighborCount: Integer;
begin
  Result := FSector.linecount;
end;

function TEngineLightSector.GetNeighbor(AIndex: Integer): ILightSector;
begin
  Result := Wrap(TSpecBaseRoutines.getNextSector(FSector.lines[AIndex], FSector));
end;

function TEngineLightSector.GetHandle: Pointer;
begin
  Result := FSector;
end;

end.
