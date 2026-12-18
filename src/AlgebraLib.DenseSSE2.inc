{ Private x86-64 two-column kernel, shared with the feasibility benchmark.
  Call only with positive Count and two readable columns on every row.
  XMM0 holds the two running sums, XMM1 their corrections. }
{$push}
{$asmmode intel}
type
  { Offsets in VectorPair are in bytes. }
  TPair = record
    Left, Right, Dest: PDouble;
    StrideBytes, Count: SizeInt;
  end;

procedure VectorPair(var P: TPair); assembler; nostackframe;
asm
  { Only volatile registers on both ABIs. K > 0, adjacent lanes may
    be unaligned. No speculative arithmetic on the unselected branch. }
  {$ifdef windows}
  mov r10, rcx
  {$else}
  mov r10, rdi
  {$endif}
  mov rax, [r10]
  mov rdx, [r10+8]
  mov r8, [r10+24]
  mov r9, [r10+32]
  xorpd xmm0, xmm0
  xorpd xmm1, xmm1
@next:
  movsd xmm2, [rax]
  unpcklpd xmm2, xmm2
  movupd xmm3, [rdx]
  mulpd xmm2, xmm3
  movapd xmm5, xmm0
  addpd xmm5, xmm2

  { Select large and small by absolute magnitude with a masked swap.
    For |value| <= |sum| the swap mask is zero. }
  movapd xmm3, xmm0
  movapd xmm4, xmm2
  psllq xmm3, 1
  psrlq xmm3, 1
  psllq xmm4, 1
  psrlq xmm4, 1
  cmpltpd xmm3, xmm4
  movapd xmm4, xmm2
  xorpd xmm4, xmm0
  andpd xmm4, xmm3
  xorpd xmm0, xmm4
  xorpd xmm2, xmm4
  subpd xmm0, xmm5
  addpd xmm0, xmm2
  addpd xmm1, xmm0
  movapd xmm0, xmm5
  add rax, 8
  add rdx, r8
  dec r9
  jnz @next
  addpd xmm0, xmm1
  mov rax, [r10+16]
  movupd [rax], xmm0
end;
{$pop}
