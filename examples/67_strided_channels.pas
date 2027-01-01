program StridedChannels;

{$mode objfpc}{$H+}

uses
  SysUtils, AlgebraLib.Vectors;

var
  Recording, Volts: TRealVector;
  Sensor: TRealVectorView;
begin
  { Three channels per frame. Read the middle sensor without gathering it. }
  Recording := TRealVector.Create(8, 3, 9, 7, 4, 6, 5, 0, 2);
  Sensor := TRealVectorView.Channel(Recording, 1, 3);
  WriteLn('Selected samples = ', Sensor.Count);
  WriteLn('Mean reading = ', Sensor.Mean:0:6);
  WriteLn('Channel norm = ', Sensor.Norm2:0:1);

  { The view keeps the original storage alive. Use a separate output buffer. }
  Recording := nil;
  SetLength(Volts, Sensor.Count);
  Sensor.ScaleInto(0.5, Volts);
  WriteLn('Calibrated volts = ', Volts[0]:0:1, ', ', Volts[1]:0:1, ', ', Volts[2]:0:1);
  WriteLn('Strided channels: success');
end.
