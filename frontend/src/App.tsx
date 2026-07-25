import { Routes, Route, BrowserRouter } from 'react-router-dom';
import { StreamLayout } from '@/layouts/StreamLayout';
import { DashboardPage } from '@/pages/DashboardPage';

function App() {
  return (
    <BrowserRouter>
      <Routes>
        <Route element={<StreamLayout />}>
          <Route path="/" element={<DashboardPage />} />
          <Route path="/:channel" element={<DashboardPage />} />
        </Route>
      </Routes>
    </BrowserRouter>
  );
}

export default App;
