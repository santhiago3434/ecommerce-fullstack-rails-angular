import { Component, EventEmitter, Output, Input, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators, AbstractControl, ValidationErrors } from '@angular/forms';
import { cpfValido, cpfMascara } from '../../shared/cpf.util';

// ⭐ LÓGICA: validator do Angular com a MESMA regra do backend (cpf.util.ts)
function cpfValidator(control: AbstractControl): ValidationErrors | null {
  if (!control.value) return null;            // o Validators.required cuida do vazio
  return cpfValido(control.value) ? null : { cpf: true };
}

@Component({
  selector: 'app-step-address',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  templateUrl: './step-address.component.html',
  styleUrls: ['./step-address.component.scss']
})
export class StepAddressComponent implements OnInit {
  @Input() initial: any;            // dados já preenchidos (para retomar a compra)
  @Output() next = new EventEmitter<void>();
  @Output() back = new EventEmitter<void>();
  @Output() addressData = new EventEmitter<any>();

  form: FormGroup;

  constructor(private fb: FormBuilder) {
    this.form = this.fb.group({
      rua: [''],
      numero: [''],
      cidade: [''],
      estado: [''],
      cpf: ['', [Validators.required, cpfValidator]]   // ⭐ CPF obrigatório e válido
    });
  }

  ngOnInit(): void {
    if (this.initial) {
      this.form.patchValue({
        rua: this.initial.rua || '',
        numero: this.initial.numero || '',
        cidade: this.initial.cidade || '',
        estado: this.initial.estado || '',
        cpf: this.initial.cpf || ''
      });
    }
  }

  submit() {
    if (this.form.valid) {
      this.addressData.emit(this.form.value);
      this.next.emit();
    } else {
      this.form.markAllAsTouched();   // mostra os erros (inclusive CPF)
    }
  }

  // ⭐ aplica a máscara 000.000.000-00 enquanto digita
  aoDigitarCpf(ev: Event) {
    const input = ev.target as HTMLInputElement;
    this.form.get('cpf')?.setValue(cpfMascara(input.value));
  }

  get cpfInvalido(): boolean {
    const c = this.form.get('cpf');
    return !!c && c.invalid && (c.dirty || c.touched);
  }

  goBack() {
    this.back.emit();
  }
}
