{******************************************************************************}
{                                                                              }
{  DelphiDoom: a renderer with one page for the tests of the menus             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.RendererMenu.FakePages;

{$I Doom32.inc}

interface

uses
  System.Classes,
  DelphiDoom.Engine.Renderer.MenuPages.Intf,
  DelphiDoom.Engine.Renderer.MenuPages.Types;

type
  /// <summary>A renderer with one page of the advanced options: a value, a slider with a value, one without</summary>
  TFakeRendererPages = class(TInterfacedObject, IEngineRendererMenuPages)
  strict private
    FLog: TStrings;
  public
    /// <summary>ALog: the changes asked</summary>
    constructor Create(const ALog: TStrings);
    /// <summary>MAIN</summary>
    function MainItemName: string;
    /// <summary>x</summary>
    function MainItemKey: Char;
    /// <summary>open_main</summary>
    function MainPageCommands: string;
    /// <summary>The page</summary>
    function Pages: TRendererMenuPages;
    /// <summary>The page after the camera, a switch at the end</summary>
    function AdvancedItems(const AGroup: TRendererMenuGroup): TRendererMenuItems;
    /// <summary>nil</summary>
    function FixStallHack: PBoolean;
    /// <summary>Writes the call in the log</summary>
    procedure Change(const AId, AChoice: Integer);
    /// <summary>value and the number</summary>
    function ValueText(const AId: Integer): string;
    /// <summary>A slider with the number as position</summary>
    function Slider(const AId: Integer): TRendererMenuSlider;
  end;

implementation

uses
  System.SysUtils;

{ TFakeRendererPages }

constructor TFakeRendererPages.Create(const ALog: TStrings);
begin
  inherited Create;
  FLog := ALog;
end;

function TFakeRendererPages.MainItemName: string;
begin
  Result := 'MAIN';
end;

function TFakeRendererPages.MainItemKey: Char;
begin
  Result := 'x';
end;

function TFakeRendererPages.MainPageCommands: string;
begin
  Result := 'open_main';
end;

function TFakeRendererPages.Pages: TRendererMenuPages;
begin
  SetLength(Result, 1);
  Result[0] := Default(TRendererMenuPage);
  Result[0].Owner := rmoAdvanced;
  Result[0].X := 5;
  Result[0].Y := 100;
  Result[0].TitlePatch := 'PATCH';
  Result[0].Items := [
    TRendererMenuItem.Change('!Mode', 'm', 7, True),
    TRendererMenuItem.SliderOf('!Power', 'p', 8, True),
    TRendererMenuItem.Gap,
    TRendererMenuItem.SliderOf('!Fog', 'f', 9, False),
    TRendererMenuItem.Gap,
    TRendererMenuItem.Change('!Reset', 'r', 10, False)];
end;

function TFakeRendererPages.AdvancedItems(const AGroup: TRendererMenuGroup): TRendererMenuItems;
begin
  Result := nil;
  if AGroup = rmgAfterCamera then
    Result := [TRendererMenuItem.PageOf('!Page...', 'p', 0), TRendererMenuItem.Switch('!Flag', 'flag', nil, 'f')];
end;

function TFakeRendererPages.FixStallHack: PBoolean;
begin
  Result := nil;
end;

procedure TFakeRendererPages.Change(const AId, AChoice: Integer);
begin
  FLog.Add(Format('change %d %d', [AId, AChoice]));
end;

function TFakeRendererPages.ValueText(const AId: Integer): string;
begin
  Result := 'value' + IntToStr(AId);
end;

function TFakeRendererPages.Slider(const AId: Integer): TRendererMenuSlider;
begin
  Result.Width := 21;
  Result.Position := AId;
  Result.Count := 30;
end;

end.
