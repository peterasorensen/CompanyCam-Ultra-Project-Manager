export interface User {
  id: string;
  email: string;
  password_hash: string;
  first_name: string;
  last_name: string;
  role: 'admin' | 'contractor' | 'client';
  created_at: Date;
  updated_at: Date;
}

export interface Project {
  id: string;
  name: string;
  description: string;
  industry: string;
  address: string;
  client_id: string;
  contractor_id: string;
  status: 'planning' | 'in_progress' | 'completed' | 'on_hold';
  start_date: Date;
  end_date?: Date;
  budget?: number;
  metadata: Record<string, any>;
  created_at: Date;
  updated_at: Date;
  deleted_at?: Date;
}

export interface Photo {
  id: string;
  project_id: string;
  user_id: string;
  url: string;
  thumbnail_url?: string;
  caption?: string;
  ai_tags: string[];
  ai_description?: string;
  metadata: Record<string, any>;
  captured_at: Date;
  created_at: Date;
  updated_at: Date;
}

export interface Checklist {
  id: string;
  project_id: string;
  name: string;
  template_id?: string;
  items: ChecklistItem[];
  created_by: string;
  created_at: Date;
  updated_at: Date;
}

export interface ChecklistItem {
  id: string;
  text: string;
  completed: boolean;
  photo_ids?: string[];
  voice_note_url?: string;
  completed_at?: Date;
  completed_by?: string;
}

export interface JWTPayload {
  userId: string;
  email: string;
  role: string;
}

export interface APIResponse<T = any> {
  success: boolean;
  data?: T;
  error?: {
    message: string;
    code: string;
    details?: any;
  };
  metadata?: {
    page?: number;
    limit?: number;
    total?: number;
  };
}
