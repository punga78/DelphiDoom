{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a fake loading of the image files }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeImageFileLoader;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.D3Backend.ImageFileLoader.Intf;

type
  /// <summary>
  ///   ID3ImageFileLoader of the tests: the names it knows give a square image of their size (the depth of a name
  ///   in Bumps becomes Bump), the others fail; every request is a line of Requests
  /// </summary>
  TTestD3BackendImageFileLoader = class(TInterfacedObject, ID3ImageFileLoader)
  strict private
    FSizes: TDictionary<AnsiString, Integer>;
    FBumps: TStringList;
    FRequests: TStringList;
  public
    /// <summary>No image is known</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The name gives a square image of ASize pixels; with ABump the program makes a normal map</summary>
    procedure Add(const AName: AnsiString; const ASize: Integer; const ABump: Boolean = False);
    /// <summary>The image of a known name ("image &lt;name&gt;" in Requests)</summary>
    function LoadImageProgram(const AName: AnsiString; out AImage: TImagingRgbaImage;
      var ADepth: TMaterialTextureDepth): Boolean;
    /// <summary>Six faces of a known name ("cube &lt;name&gt; &lt;kind&gt;" in Requests)</summary>
    function LoadCubeImages(const AName: AnsiString; const ACubeMap: TMaterialCubeMap; out AFaces: TArray<TBytes>;
      out ASize: Integer): Boolean;
    /// <summary>The requests, in order</summary>
    property Requests: TStringList read FRequests;
  end;

implementation

{ TTestD3BackendImageFileLoader }

constructor TTestD3BackendImageFileLoader.Create;
begin
  inherited Create;
  FSizes := TDictionary<AnsiString, Integer>.Create;
  FBumps := TStringList.Create;
  FRequests := TStringList.Create;
end;

destructor TTestD3BackendImageFileLoader.Destroy;
begin
  FRequests.Free;
  FBumps.Free;
  FSizes.Free;
  inherited Destroy;
end;

procedure TTestD3BackendImageFileLoader.Add(const AName: AnsiString; const ASize: Integer; const ABump: Boolean);
begin
  FSizes.AddOrSetValue(AName, ASize);
  if ABump then
    FBumps.Add(string(AName));
end;

function TTestD3BackendImageFileLoader.LoadImageProgram(const AName: AnsiString; out AImage: TImagingRgbaImage;
  var ADepth: TMaterialTextureDepth): Boolean;
var
  LSize: Integer;
begin
  FRequests.Add('image ' + string(AName));
  AImage := Default(TImagingRgbaImage);
  Result := FSizes.TryGetValue(AName, LSize);
  if not Result then
    Exit;
  AImage := TImagingRgbaImage.Create(LSize, LSize);
  if FBumps.IndexOf(string(AName)) >= 0 then
    ADepth := TMaterialTextureDepth.Bump;
end;

function TTestD3BackendImageFileLoader.LoadCubeImages(const AName: AnsiString; const ACubeMap: TMaterialCubeMap;
  out AFaces: TArray<TBytes>; out ASize: Integer): Boolean;
var
  LFace: Integer;
begin
  FRequests.Add('cube ' + string(AName) + ' ' + IntToStr(Ord(ACubeMap)));
  SetLength(AFaces, 6);
  Result := FSizes.TryGetValue(AName, ASize);
  if not Result then
    Exit;
  for LFace := 0 to 5 do
    SetLength(AFaces[LFace], ASize * ASize * 4);
end;

end.
