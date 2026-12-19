{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - base of the music backends                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Music.BackendBase;

interface

uses
  DelphiDoom.Audio.Types,
  DelphiDoom.Audio.Intf;

type
  /// <summary>
  ///   Every method does nothing, except Register: a backend writes only what its format needs
  /// </summary>
  TEngineMusicBackendBase = class(TInterfacedObject, IMusicBackend)
  public
    /// <summary>
    ///   Called once when the music system starts. The base class does nothing; a backend overrides it to open its
    ///   device or tables.
    /// </summary>
    procedure Initialize; virtual;
    /// <summary>
    ///   Called when the music system stops. The base class does nothing; a backend overrides it to release what
    ///   Initialize opened.
    /// </summary>
    procedure Shutdown; virtual;
    /// <summary>
    ///   Abstract: a backend reads the music lump at AData with size ASize, returns in AContext the handle that the
    ///   other calls use and a TMusicRegisterResult telling whether the data could be used by this backend.
    /// </summary>
    function Register(AData: Pointer; ASize: Integer;
      out AContext: NativeInt): TMusicRegisterResult; virtual; abstract;
    /// <summary>
    ///   Starts the registered song AContext, repeating it when ALooping is True. The base class does nothing.
    /// </summary>
    procedure Play(AContext: NativeInt; ALooping: Boolean); virtual;
    /// <summary>
    ///   Stops the song AContext. The base class does nothing.
    /// </summary>
    procedure Stop(AContext: NativeInt); virtual;
    /// <summary>
    ///   Pauses the song AContext. The base class does nothing.
    /// </summary>
    procedure Pause(AContext: NativeInt); virtual;
    /// <summary>
    ///   Resumes the song AContext after a pause. The base class does nothing.
    /// </summary>
    procedure Resume(AContext: NativeInt); virtual;
    /// <summary>
    ///   Releases the song AContext made by Register. The base class does nothing.
    /// </summary>
    procedure Unregister(AContext: NativeInt); virtual;
    /// <summary>
    ///   Applies the music volume AVolume. The base class does nothing.
    /// </summary>
    procedure SetVolume(AVolume: Integer); virtual;
    /// <summary>
    ///   Periodic work of the backend, such as feeding buffers. The base class does nothing.
    /// </summary>
    procedure Process; virtual;
    /// <summary>
    ///   Called before a new song is registered, so the backend can drop what belongs to the previous one. The base
    ///   class does nothing.
    /// </summary>
    procedure PrepareForNewSong; virtual;
  end;

implementation

{ TEngineMusicBackendBase }

procedure TEngineMusicBackendBase.Initialize;
begin
end;

procedure TEngineMusicBackendBase.Shutdown;
begin
end;

procedure TEngineMusicBackendBase.Play(AContext: NativeInt; ALooping: Boolean);
begin
end;

procedure TEngineMusicBackendBase.Stop(AContext: NativeInt);
begin
end;

procedure TEngineMusicBackendBase.Pause(AContext: NativeInt);
begin
end;

procedure TEngineMusicBackendBase.Resume(AContext: NativeInt);
begin
end;

procedure TEngineMusicBackendBase.Unregister(AContext: NativeInt);
begin
end;

procedure TEngineMusicBackendBase.SetVolume(AVolume: Integer);
begin
end;

procedure TEngineMusicBackendBase.Process;
begin
end;

procedure TEngineMusicBackendBase.PrepareForNewSong;
begin
end;

end.
