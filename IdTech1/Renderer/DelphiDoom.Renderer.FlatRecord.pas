{******************************************************************************}
{                                                                              }
{  DelphiDoom: renderer library - a new record of a flat                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
//
// The record of a flat of R_InitFlats and R_AppendFlat (issue #266)

unit DelphiDoom.Renderer.FlatRecord;

{$I DelphiDoom.Renderer.inc}

interface

type
  /// <summary>Prepares the record of a flat of the engine before its fields are written</summary>
  TRendererFlatRecord = class sealed
  public
    /// <summary>
    ///   Puts to zero the whole record, so the fields that the caller does not write have a
    ///   known value: size 0 (no FLATINFO size), no external texture. The record comes from
    ///   a memory that is not zeroed; its layout depends on the renderer, only its size is needed
    /// </summary>
    class procedure Clear(const AFlat: Pointer; const ARecordSize: NativeInt); static;
  end;

implementation

{ TRendererFlatRecord }

class procedure TRendererFlatRecord.Clear(const AFlat: Pointer; const ARecordSize: NativeInt);
begin
  FillChar(AFlat^, ARecordSize, 0);
end;

end.
