import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../environments/environment';

export interface ProdutoRecomendado {
  id: number;
  nome: string;
  categoria: string;
  preco: number;
  descricao: string;
}

export interface RespostaAssistente {
  resposta: string;
  produtos: ProdutoRecomendado[];
  modo: string;
}

@Injectable({ providedIn: 'root' })
export class AssistenteService {
  // environment.apiUrl = '/api' -> o Nginx reescreve para /api/v1 no backend.
  private readonly apiUrl = environment.apiUrl;

  constructor(private http: HttpClient) { }

  perguntar(mensagem: string): Observable<RespostaAssistente> {
    return this.http.post<RespostaAssistente>(`${this.apiUrl}/assistente`, { mensagem });
  }
}
