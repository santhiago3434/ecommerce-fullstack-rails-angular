import { Component, OnInit } from '@angular/core';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule } from '@angular/forms';
import { RouterModule } from '@angular/router';
import { CommonModule } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { environment } from '../../environments/environment';

@Component({
  selector: 'app-contato',
  standalone: true,
  imports: [RouterModule, ReactiveFormsModule, CommonModule],
  templateUrl: './contato.component.html',
  styleUrls: ['./contato.component.scss']
})
export class ContatoComponent implements OnInit {
  formContato: FormGroup;
  enviando = false;

  constructor(private fb: FormBuilder, private http: HttpClient) {
    this.formContato = this.fb.group({
      nome: ["", [Validators.required, Validators.minLength(4)]],
      assunto: ["", [Validators.required, Validators.minLength(3)]],
      email: ["", [Validators.required, Validators.email]],
      telefone: ["", [Validators.required, Validators.pattern(/^\d{10,11}$/)]],
      mensagem: ["", [Validators.required, Validators.minLength(10)]]
    });
  }

  ngOnInit(): void {}

  enviarFormulario(): void {
    if (this.formContato.invalid) {
      this.formContato.markAllAsTouched();
      return;
    }

    this.enviando = true;
    this.http.post(`${environment.apiUrl}/contato`, { contato: this.formContato.value }).subscribe({
      next: () => {
        this.enviando = false;
        alert('Mensagem enviada com sucesso! Em breve retornaremos. 📬');
        this.formContato.reset();
      },
      error: () => {
        this.enviando = false;
        alert('Não foi possível enviar agora. Tente novamente mais tarde.');
      }
    });
  }
}