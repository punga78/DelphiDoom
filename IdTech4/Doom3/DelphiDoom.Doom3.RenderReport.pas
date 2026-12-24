{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the summary of the backend                     }
{                                                                              }
{  The lines that the modes with a backend print at the end: the images of the }
{  table and those that could not be loaded, the programs, the surfaces the    }
{  adapter could not give whole, the shadows left out, the cinematics, the     }
{  warnings of the backend. Written for this repository; licensed under the    }
{  GNU General Public License, version 2 or later.                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RenderReport;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Backend.Renderer,
  DelphiDoom.Doom3.BackendLog;

type
  /// <summary>The lines of the summary of a renderer and of its log</summary>
  TD3RenderReport = class sealed
  public
    /// <summary>
    ///   backend images, backend image not loaded (one for each), backend programs, backend scene, backend warnings
    ///   and backend warning (one for each distinct warning)
    /// </summary>
    class function Lines(const ARenderer: TD3BackendRenderer; const ALog: TD3BackendLog): TArray<string>; static;
  end;

implementation

uses
  System.SysUtils;

const
  SImages = 'backend images: %d in the table (%d of files: %d loaded, %d not loaded)';
  SImageNotLoaded = 'backend image not loaded: %s';
  SPrograms = 'backend programs: %d in the table, %d loaded, ARB2 path %d';
  SScene = 'backend scene: %d surfaces without whole vertexes, %d gui surfaces not drawn, %d shadows left out, ' +
    '%d cinematics opened';
  SWarnings = 'backend warnings: %d (%d distinct)';
  SWarning = 'backend warning: %s';

{ TD3RenderReport }

class function TD3RenderReport.Lines(const ARenderer: TD3BackendRenderer; const ALog: TD3BackendLog): TArray<string>;
var
  LName: AnsiString;
  LIndex, LLoaded: Integer;
  LWarning: string;
begin
  Result := [Format(SImages, [ARenderer.Images.ImageCount, ARenderer.Images.FileImageCount,
    ARenderer.Images.LoadedFileCount, ARenderer.Images.DefaultedFileCount])];
  for LName in ARenderer.Images.DefaultedFileNames do
    Result := Result + [Format(SImageNotLoaded, [string(LName)])];
  LLoaded := 0;
  for LIndex := 0 to ARenderer.Programs.Count - 1 do
    if ARenderer.Programs.Entry(LIndex).Ident <> 0 then
      Inc(LLoaded);
  Result := Result + [Format(SPrograms, [ARenderer.Programs.Count, LLoaded, Ord(ARenderer.Programs.AllowArb2Path)])];
  Result := Result + [Format(SScene, [ARenderer.Adapter.PartialSurfaces, ARenderer.Adapter.GuiSurfaces,
    ARenderer.Shadows.Skipped, ARenderer.Cinematics.Opened])];
  Result := Result + [Format(SWarnings, [ALog.Warnings, ALog.Distinct.Count])];
  for LWarning in ALog.Distinct do
    Result := Result + [Format(SWarning, [LWarning])];
end;

end.
