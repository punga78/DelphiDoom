{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idPVS (the dump and the result)}
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PVS.Replay;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Render.World.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Factory, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.PVS.Types,
  DelphiDoom.D3Game.PVS.Intf, DelphiDoom.D3Game.PVS, DelphiDoom.Tests.IdLib.Fakes,
  DelphiDoom.Tests.D3Game.PVS.Printer;

type
  /// <summary>The dump of the portals of a render world and the result of the PVS over it, as the C++ harness reads and writes them</summary>
  TD3PVSReplay = class sealed
  public
    /// <summary>The dump of the portals of the world, as the harness reads it</summary>
    class function Dump(const AWorld: ID3RenderWorld): string; static;
    /// <summary>What the PVS prints at Init and the set of every area, as the harness writes it</summary>
    class function Result(const AWorld: ID3RenderWorld): string; static;
    /// <summary>A render world over the text of a .proc file (<c>maps/AName.proc</c>)</summary>
    class function WorldFromProc(const AText: AnsiString; const AName: AnsiString): ID3RenderWorld; static;
  end;

implementation

{ TD3PVSReplay }

class function TD3PVSReplay.Dump(const AWorld: ID3RenderWorld): string;
var
  LBuilder: TStringBuilder;
  LArea, LIndex, LPoint: Integer;
  LPortal: TD3ExitPortal;

  function Bits(const AValue: Single): string;
  var
    LValue: Cardinal;
  begin
    Move(AValue, LValue, SizeOf(LValue));
    Result := IntToHex(LValue, 8);
  end;

begin
  LBuilder := TStringBuilder.Create;
  try
    LBuilder.Append('areas ').Append(AWorld.Areas.NumAreas).Append(#10);
    for LArea := 0 to AWorld.Areas.NumAreas - 1 do
    begin
      LBuilder.Append('a ').Append(LArea).Append(' ').Append(AWorld.Areas.NumPortalsInArea(LArea)).Append(#10);
      for LIndex := 0 to AWorld.Areas.NumPortalsInArea(LArea) - 1 do
      begin
        LPortal := AWorld.Areas.GetPortal(LArea, LIndex);
        LBuilder.Append('p ').Append(LPortal.Areas[1]).Append(' ').Append(Length(LPortal.Points));
        for LPoint := 0 to High(LPortal.Points) do
          LBuilder.Append(' ').Append(Bits(LPortal.Points[LPoint].X)).Append(' ').Append(Bits(LPortal.Points[LPoint].Y))
            .Append(' ').Append(Bits(LPortal.Points[LPoint].Z));
        LBuilder.Append(#10);
      end;
    end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

class function TD3PVSReplay.Result(const AWorld: ID3RenderWorld): string;
var
  LPrinter: TD3PVSTestPrinter;
  LPrinterRef: ID3GamePrinter;
  LPVS: ID3PVS;
  LBuilder: TStringBuilder;
  LArea, LOther: Integer;
  LHandle: TD3PVSHandle;
begin
  LPrinter := TD3PVSTestPrinter.Create;
  LPrinterRef := LPrinter;
  LPVS := TD3PVS.Create(AWorld, LPrinterRef);
  LPVS.Init;
  LBuilder := TStringBuilder.Create;
  try
    LBuilder.Append(LPrinter.Lines);
    for LArea := 0 to LPVS.NumAreas - 1 do
    begin
      LHandle := LPVS.SetupCurrentPVS(LArea, D3_PVS_ALL_PORTALS_OPEN);
      LBuilder.Append('PVS ').Append(LArea).Append(' ');
      for LOther := 0 to LPVS.NumAreas - 1 do
        if LPVS.InCurrentPVS(LHandle, LOther) then
          LBuilder.Append('1')
        else
          LBuilder.Append('0');
      LBuilder.Append(#10);
      LPVS.FreeCurrentPVS(LHandle);
    end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

class function TD3PVSReplay.WorldFromProc(const AText: AnsiString; const AName: AnsiString): ID3RenderWorld;
var
  LFilesObject: TIdLibMemoryFileSystem;
  LFiles: IIdLibFileSystem;
begin
  LFilesObject := TIdLibMemoryFileSystem.Create;
  LFiles := LFilesObject;
  LFilesObject.SetFile('maps/' + AName + '.proc', AText);
  Result := TD3RenderFactory.CreateWorld(LFiles, nil);
  Assert.IsTrue(Result.InitFromMap('maps/' + AName));
end;

end.
