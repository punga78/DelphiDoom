{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images of the image programs  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeProgramImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.Imaging.Rgba.Image,
  DelphiDoom.Imaging.ImageProgram.Intf;

type
  /// <summary>IImagingProgramSource of the tests: the images by name, every request kept</summary>
  TTestD3BackendProgramImages = class(TInterfacedObject, IImagingProgramSource)
  strict private
    FImages: TDictionary<string, TImagingRgbaImage>;
    FRequests: TStringList;
  public
    /// <summary>No image</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The image of the name</summary>
    procedure Add(const AName: string; const AImage: TImagingRgbaImage);
    /// <summary>The image of the name; False for an unknown one</summary>
    function TryLoad(const AName: string; const AWantPixels: Boolean; out AImage: TImagingRgbaImage;
      out ATimestamp: Int64): Boolean;
    /// <summary>The names asked, in order</summary>
    property Requests: TStringList read FRequests;
  end;

implementation

{ TTestD3BackendProgramImages }

constructor TTestD3BackendProgramImages.Create;
begin
  inherited Create;
  FImages := TDictionary<string, TImagingRgbaImage>.Create;
  FRequests := TStringList.Create;
end;

destructor TTestD3BackendProgramImages.Destroy;
begin
  FRequests.Free;
  FImages.Free;
  inherited Destroy;
end;

procedure TTestD3BackendProgramImages.Add(const AName: string; const AImage: TImagingRgbaImage);
begin
  FImages.AddOrSetValue(AName, AImage);
end;

function TTestD3BackendProgramImages.TryLoad(const AName: string; const AWantPixels: Boolean;
  out AImage: TImagingRgbaImage; out ATimestamp: Int64): Boolean;
begin
  FRequests.Add(AName);
  AImage := Default(TImagingRgbaImage);
  Result := FImages.TryGetValue(AName, AImage);
  if Result then
    ATimestamp := 1
  else
    ATimestamp := IMAGING_TIMESTAMP_NOT_FOUND;
end;

end.
