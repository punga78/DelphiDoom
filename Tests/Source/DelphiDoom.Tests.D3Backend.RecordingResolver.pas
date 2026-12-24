{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the references of the materials   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.RecordingResolver;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf;

type
  /// <summary>
  ///   ID3BackendImageResolver in front of another one: every reference becomes a line of the harness of the images
  ///   (ref &lt;filter&gt; &lt;allowDownSize&gt; &lt;repeat&gt; &lt;depth&gt; &lt;cube&gt; &lt;name&gt;) and the images given are kept in
  ///   the same order
  /// </summary>
  TTestD3BackendRecordingResolver = class(TInterfacedObject, ID3BackendImageResolver)
  strict private
    FInner: ID3BackendImageResolver;
    FLines: TStringList;
    FImages: TInterfaceList;
  public
    /// <summary>In front of AInner</summary>
    constructor Create(const AInner: ID3BackendImageResolver);
    destructor Destroy; override;
    /// <summary>The image of AInner; the reference and the image kept</summary>
    function ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
    /// <summary>The lines of the references</summary>
    property Lines: TStringList read FLines;
    /// <summary>The images given, one for each line</summary>
    property Images: TInterfaceList read FImages;
  end;

implementation

uses
  System.SysUtils;

{ TTestD3BackendRecordingResolver }

constructor TTestD3BackendRecordingResolver.Create(const AInner: ID3BackendImageResolver);
begin
  inherited Create;
  FInner := AInner;
  FLines := TStringList.Create;
  FImages := TInterfaceList.Create;
end;

destructor TTestD3BackendRecordingResolver.Destroy;
begin
  FImages.Free;
  FLines.Free;
  inherited Destroy;
end;

function TTestD3BackendRecordingResolver.ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
begin
  Result := FInner.ResolveImage(AImage);
  FLines.Add(Format('ref %d %d %d %d %d %s', [Ord(AImage.Filter), Ord(AImage.AllowPicmip), Ord(AImage.RepeatMode),
    Ord(AImage.Depth), Ord(AImage.CubeMap), string(AImage.Name)]));
  FImages.Add(Result);
end;

end.
