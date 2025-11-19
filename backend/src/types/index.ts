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
  description?: string;
  industry?: string;
  template_id?: string;
  is_archived: boolean;
  is_default: boolean;
  total_items: number;
  completed_items: number;
  progress_percentage: number;
  created_by: string;
  created_at: Date;
  updated_at: Date;
}

export interface ChecklistItem {
  id: string;
  checklist_id: string;
  title: string;
  item_description?: string;
  is_completed: boolean;
  completed_at?: Date;
  completed_by?: string;
  completion_method?: 'Manual' | 'Voice' | 'Photo Detection' | 'Video Detection' | 'Auto Completed';
  order_index: number;
  is_required: boolean;
  is_blocked: boolean;
  block_reason?: string;
  estimated_duration?: number;
  actual_duration?: number;
  priority: 'low' | 'medium' | 'high' | 'critical';
  dependency_ids: string[];
  photo_ids: string[];
  video_ids: string[];
  voice_note_urls: string[];
  ai_detection_confidence?: number;
  ai_detection_method?: string;
  created_at: Date;
  updated_at: Date;
}

export interface MediaAttachment {
  id: string;
  checklist_item_id: string;
  media_type: 'Photo' | 'Video' | 'Voice Note';
  url: string;
  thumbnail_url?: string;
  file_name: string;
  file_size?: number;
  mime_type?: string;
  uploaded_at: Date;
  uploaded_by?: string;
  ai_analysis_result?: string;
  ai_confidence?: number;
  detected_tasks: string[];
  analysis_completed_at?: Date;
  duration?: number;
  frame_count?: number;
  analyzed_frames?: VideoFrame[];
}

export interface VideoFrame {
  timestamp: number;
  analysis_result: string;
  confidence: number;
  detected_items: string[];
}

export interface ChecklistTemplate {
  id: string;
  name: string;
  description?: string;
  industry?: string;
  category?: 'Installation' | 'Inspection' | 'Maintenance' | 'Repair' | 'Safety' | 'Quality Control' | 'Project Setup' | 'Project Closeout' | 'Custom';
  is_default: boolean;
  is_custom: boolean;
  created_by?: string;
  usage_count: number;
  created_at: Date;
  updated_at: Date;
}

export interface TemplateItem {
  id: string;
  template_id: string;
  title: string;
  item_description?: string;
  order_index: number;
  is_required: boolean;
  dependency_ids: string[];
  estimated_duration?: number;
  suggested_photos: string[];
  ai_detection_keywords: string[];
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
