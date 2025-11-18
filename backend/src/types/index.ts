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
  // Inference fields
  original_image_url?: string;
  inference_image_url?: string;
  inference_data?: InferenceData;
  model_version?: string;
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

// ML Inference Types
export interface BoundingBox {
  x: number;
  y: number;
  width: number;
  height: number;
}

export interface Prediction {
  class: string;
  confidence: number;
  bbox?: BoundingBox;
  label?: string;
  polygon?: Array<{ x: number; y: number }>;
  attributes?: Record<string, any>;
}

export interface InferenceSummary {
  total_detections: number;
  primary_issue?: string;
  avg_confidence: number;
  severity?: 'low' | 'medium' | 'high' | 'critical';
  categories?: Record<string, number>;
}

export interface InferenceData {
  predictions: Prediction[];
  summary?: InferenceSummary;
  inference_timestamp?: string;
  processing_time_ms?: number;
  model_name?: string;
  model_confidence_threshold?: number;
  raw_output?: Record<string, any>;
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

export interface WebSocketConnection {
  connectionId: string;
  userId: string;
  connectedAt: Date;
  openaiSessionId?: string;
}

export interface AudioChunkMessage {
  action: 'sendAudio';
  data: {
    audio: string; // base64 encoded audio
    sampleRate?: number;
  };
}

export interface TranscriptionDeltaMessage {
  type: 'transcription.delta';
  data: {
    delta: string;
    itemId: string;
  };
}

export interface StructuredOutputMessage {
  type: 'structured.output';
  data: {
    projectName?: string;
    description?: string;
    industry?: string;
    address?: string;
    budget?: number;
    startDate?: string;
  };
}

export interface ErrorMessage {
  type: 'error';
  data: {
    message: string;
    code: string;
  };
}

export type WebSocketMessage =
  | AudioChunkMessage
  | TranscriptionDeltaMessage
  | StructuredOutputMessage
  | ErrorMessage;
