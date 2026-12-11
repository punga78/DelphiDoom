{******************************************************************************}
{                                                                              }
{  DelphiDoom: d_video                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit d_video;
// stub of the harness: the screen that event.pas puts back after a film with the VR helmet (never, here)
interface
uses g_delphi, r_public_h;
type
  pic_t = packed record
    width: smallint;
    height: smallint;
    orgx: smallint;
    orgy: smallint;
    data: byte;
  end;
  Ppic_t = ^pic_t;
var
  screen: PByteArray;
  ylookup: array[0..MAX_VIEW_HEIGHT - 1] of PByteArray;
implementation
end.
