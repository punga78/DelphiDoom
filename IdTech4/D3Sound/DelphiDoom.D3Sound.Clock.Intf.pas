{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the time of the mixing                     }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.Clock.Intf;

{$I DelphiDoom.D3Sound.inc}

interface

type
  /// <summary><c>soundSystemLocal.GetCurrent44kHzTime</c>: the sound system tells its worlds where the mixing is</summary>
  ID3SoundClock = interface
    ['{2E74B9D1-05C3-4A8F-B6E2-9D13F08A7C45}']
    /// <summary>The time of the last block mixed, in samples at 44100 Hz since the system started</summary>
    function GetCurrent44kHzTime: Integer;
  end;

implementation

end.
