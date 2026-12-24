{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - the table of the decoders                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{  Port of the list of texture managers of t_main.pas (GetImageFormat)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.Formats;

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image, DelphiDoom.Texture.Intf,
  DelphiDoom.Texture.TextureFormats.Intf;

type
  /// <summary>The decoders that the engine has, found by extension</summary>
  TTextureFormats = class(TInterfacedObject, ITextureFormats)
  strict private
    FDecoders: TArray<ITextureDecoder>;
  public
    /// <summary>
    ///   Keeps a copy of the list of decoders; raises EArgumentNilException if one of them is nil.
    /// </summary>
    /// <param name="ADecoders">The decoders in the order of their registration</param>
    constructor Create(const ADecoders: TArray<ITextureDecoder>);
    /// <summary>
    /// Finds a decoder by extension, searching from the last registered; matching is a substring match
    /// of the upper-case text.
    /// </summary>
    /// <returns>The decoder, or nil if none matches.</returns>
    function FindDecoder(const AExtension: string): ITextureDecoder;
    /// <summary>
    /// True if the extension equals, ignoring case, the extension of one decoder (no substring
    /// matching).
    /// </summary>
    function IsKnownExtension(const AExtension: string): Boolean;
    /// <summary>
    /// Extensions of the decoders in registration order, in capitals with the dot.
    /// </summary>
    function Extensions: TArray<string>;
    /// <summary>
    /// Decodes with the decoder found for the extension.
    /// </summary>
    /// <returns>False if there is no decoder or the decoder fails; the image may then be half
    /// written.</returns>
    function Decode(const AExtension: string; const ASource: TBytes;
      const AImage: TTextureImage): Boolean;
  end;

implementation

{ TTextureFormats }

constructor TTextureFormats.Create(const ADecoders: TArray<ITextureDecoder>);
var
  LDecoder: ITextureDecoder;
begin
  inherited Create;
  for LDecoder in ADecoders do
    if not Assigned(LDecoder) then
      raise EArgumentNilException.Create('ADecoders');
  FDecoders := Copy(ADecoders);
end;

function TTextureFormats.FindDecoder(const AExtension: string): ITextureDecoder;
var
  LExtension: string;
  LIndex: Integer;
begin
  LExtension := UpperCase(AExtension);
  // the last decoder that was added is the first one asked, and it is enough that its
  // extension contains the text: it is what the old linked list did
  for LIndex := High(FDecoders) downto 0 do
    if Pos(LExtension, FDecoders[LIndex].Extension) > 0 then
      Exit(FDecoders[LIndex]);
  Result := nil;
end;

function TTextureFormats.IsKnownExtension(const AExtension: string): Boolean;
var
  LDecoder: ITextureDecoder;
begin
  for LDecoder in FDecoders do
    if SameText(LDecoder.Extension, AExtension) then
      Exit(True);
  Result := False;
end;

function TTextureFormats.Extensions: TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(FDecoders));
  for LIndex := 0 to High(FDecoders) do
    Result[LIndex] := FDecoders[LIndex].Extension;
end;

function TTextureFormats.Decode(const AExtension: string; const ASource: TBytes;
  const AImage: TTextureImage): Boolean;
var
  LDecoder: ITextureDecoder;
begin
  LDecoder := FindDecoder(AExtension);
  Result := Assigned(LDecoder) and LDecoder.Decode(ASource, AImage);
end;

end.
