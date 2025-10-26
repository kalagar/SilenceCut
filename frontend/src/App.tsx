import React, { useState, useEffect } from 'react';
import axios from 'axios';
import VideoUpload from './components/VideoUpload';
import TaskList from './components/TaskList';
import ConvertedVideosList from './components/ConvertedVideosList';
import { VideoProcessingTask } from './types';
import './App.css';

const API_BASE_URL = process.env.REACT_APP_API_URL || 'http://localhost:8000/api';

const App: React.FC = () => {
  const [tasks, setTasks] = useState<VideoProcessingTask[]>([]);
  const [loading, setLoading] = useState<boolean>(false);

  const fetchTasks = async (): Promise<void> => {
    try {
      const response = await axios.get<VideoProcessingTask[]>(`${API_BASE_URL}/tasks/`);
      setTasks(response.data);
    } catch (error) {
      console.error('Error fetching tasks:', error);
    }
  };

  useEffect(() => {
    fetchTasks();
    // Poll for updates every 2 seconds
    const interval = setInterval(fetchTasks, 2000);
    return () => clearInterval(interval);
  }, []);

  const handleTaskCreated = (newTask: VideoProcessingTask): void => {
    setTasks(prevTasks => [newTask, ...prevTasks]);
  };

  const handleTaskDeleted = (taskId: string): void => {
    setTasks(prevTasks => prevTasks.filter(task => task.id !== taskId));
  };

  const handleTaskUpdated = (updatedTask: VideoProcessingTask): void => {
    setTasks(prevTasks => 
      prevTasks.map(task => 
        task.id === updatedTask.id ? updatedTask : task
      )
    );
  };

  return (
    <div className="App">
      <header className="App-header">
        <h1>SilenceCut</h1>
        <p>Remove silence from your videos with ease</p>
      </header>
      
      <div className="container">
        <VideoUpload onTaskCreated={handleTaskCreated} />
        <TaskList 
          tasks={tasks} 
          onTaskDeleted={handleTaskDeleted}
          onTaskUpdated={handleTaskUpdated}
          loading={loading}
        />
        <ConvertedVideosList 
          tasks={tasks} 
          onTaskDeleted={handleTaskDeleted}
          loading={loading}
        />
      </div>
    </div>
  );
}

export default App;
